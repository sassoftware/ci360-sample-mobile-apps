package com.ci360.mobile.core;

import java.util.Collections;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.ScheduledThreadPoolExecutor;
import java.util.concurrent.ThreadFactory;
import java.util.concurrent.TimeUnit;

/**
 * The sole Android mapping from canonical CI360 operation IDs to platform effects.
 *
 * Kotlin, React Native and Flutter compile this exact source file. Their adapters own
 * framework concerns (Activity callbacks, local storage and view presentation), while this
 * class owns operation identity, dispatch and the cross-runtime result envelope.
 */
public final class CI360AndroidExecutor {
    public enum Outcome {
        COMPLETED("completed"),
        QUEUED("queued"),
        REQUESTED("requested"),
        INVOKED("invoked");

        private final String wireValue;

        Outcome(String wireValue) {
            this.wireValue = wireValue;
        }

        public String wireValue() {
            return wireValue;
        }
    }

    public interface Adapter {
        void initialize(Map<String, Object> inputs, Callback callback);
        void shutdown(Map<String, Object> inputs, Callback callback);
        void attachIdentity(Map<String, Object> inputs, Callback callback);
        void detachIdentity(Map<String, Object> inputs, boolean reinitialize, Callback callback);
        void restartSession(Map<String, Object> inputs, Callback callback);
        void resetDeviceId(Map<String, Object> inputs, Callback callback);
        void readDiagnostics(Map<String, Object> inputs, Callback callback);
        void sendEvent(Map<String, Object> inputs, boolean cart, Callback callback);
        void trackPage(Map<String, Object> inputs, Callback callback);
        void loadContent(Map<String, Object> inputs, Callback callback);
        void presentContent(Map<String, Object> inputs, Callback callback);
        void signalSpot(Map<String, Object> inputs, Callback callback);
        void registerMessaging(Map<String, Object> inputs, Callback callback);
        void readLocationPermissions(Map<String, Object> inputs, Callback callback);
        void monitorLocation(Map<String, Object> inputs, Callback callback);
        void manageTenant(Map<String, Object> inputs, Callback callback);
        void manageSpotDefinitions(Map<String, Object> inputs, Callback callback);
        void manageDebugLog(Map<String, Object> inputs, Callback callback);
        void manageNotifications(Map<String, Object> inputs, Callback callback);
        void initializeVisitor(Map<String, Object> inputs, Callback callback);
        void sendVisitorEvent(Map<String, Object> inputs, Callback callback);
        void sendKnownUserEvent(Map<String, Object> inputs, Callback callback);
        void attachServerIdentity(Map<String, Object> inputs, Callback callback);
        void detachServerIdentity(Map<String, Object> inputs, Callback callback);
        void fetchServerContent(Map<String, Object> inputs, Callback callback);
    }

    public interface Callback {
        void onSuccess(Result result);
        void onFailure(Failure failure);
        default void onCancellationRequested(Runnable cleanup) {}
    }

    public static final class Result {
        private final Outcome outcome;
        private final Map<String, Object> values;

        public Result(Outcome outcome, Map<String, Object> values) {
            if (outcome == null) {
                throw new IllegalArgumentException("outcome is required");
            }
            this.outcome = outcome;
            this.values = Collections.unmodifiableMap(
                new LinkedHashMap<>(values == null
                    ? Collections.<String, Object>emptyMap()
                    : values)
            );
        }

        public Outcome outcome() {
            return outcome;
        }

        public Map<String, Object> values() {
            return values;
        }

        public Map<String, Object> toWireMap() {
            Map<String, Object> wire = new LinkedHashMap<>(values);
            wire.put("outcome", outcome.wireValue());
            return wire;
        }

        public static Result completed(Map<String, Object> values) {
            return new Result(Outcome.COMPLETED, values);
        }
    }

    public static final class Failure {
        private final String code;
        private final String message;
        private final Throwable cause;

        public Failure(String code, String message, Throwable cause) {
            this.code = code == null || code.trim().isEmpty()
                ? "ci360_operation_failed"
                : code;
            this.message = message == null || message.trim().isEmpty()
                ? "CI360 operation failed."
                : message;
            this.cause = cause;
        }

        public String code() {
            return code;
        }

        public String message() {
            return message;
        }

        public Throwable cause() {
            return cause;
        }
    }

    private static final long DEFAULT_TIMEOUT_MILLIS = 30_000L;
    private static final ScheduledThreadPoolExecutor TIMEOUTS =
        new ScheduledThreadPoolExecutor(1, new ThreadFactory() {
            @Override
            public Thread newThread(Runnable work) {
                Thread thread = new Thread(work, "ci360-operation-timeout");
                thread.setDaemon(true);
                return thread;
            }
        });

    static {
        TIMEOUTS.setRemoveOnCancelPolicy(true);
    }

    private final Adapter adapter;
    private final long timeoutMillis;

    public CI360AndroidExecutor(Adapter adapter) {
        this(adapter, DEFAULT_TIMEOUT_MILLIS);
    }

    CI360AndroidExecutor(Adapter adapter, long timeoutMillis) {
        if (adapter == null) {
            throw new IllegalArgumentException("adapter is required");
        }
        if (timeoutMillis <= 0) {
            throw new IllegalArgumentException("timeoutMillis must be positive");
        }
        this.adapter = adapter;
        this.timeoutMillis = timeoutMillis;
    }

    public void execute(
        String operation,
        Map<String, Object> inputs,
        Callback callback
    ) {
        if (callback == null) {
            throw new IllegalArgumentException("callback is required");
        }
        if (operation == null || operation.trim().isEmpty()) {
            callback.onFailure(new Failure(
                "missing_operation",
                "Action operation is missing.",
                null
            ));
            return;
        }
        GeneratedCI360AndroidOperations.Action action =
            GeneratedCI360AndroidOperations.actionFor(operation);
        if (action == null) {
            callback.onFailure(new Failure(
                "unknown_operation",
                "Unknown canonical operation '" + operation + "'.",
                null
            ));
            return;
        }
        Map<String, Object> immutableInputs =
            inputs == null
                ? Collections.<String, Object>emptyMap()
                : Collections.unmodifiableMap(new LinkedHashMap<>(inputs));
        String validation = GeneratedCI360AndroidOperations.validate(
            action,
            immutableInputs
        );
        if (validation == null) validation = validateSemantics(action, immutableInputs);
        if (validation != null) {
            callback.onFailure(new Failure("invalid_inputs", validation, null));
            return;
        }
        CompletionGate gate = new CompletionGate(
            outcomeCallback(action, callback),
            timeoutMillis
        );
        try {
            dispatch(
                action,
                immutableInputs,
                gate
            );
        } catch (RuntimeException exception) {
            gate.onFailure(new Failure(
                "adapter_exception",
                exception.getMessage(),
                exception
            ));
        }
    }

    private static final class CompletionGate implements Callback {
        private final Callback delegate;
        private final List<Runnable> cleanupHandlers = new ArrayList<>();
        private final ScheduledFuture<?> timeout;
        private boolean finished;
        private boolean timedOut;

        CompletionGate(Callback delegate, long timeoutMillis) {
            this.delegate = delegate;
            this.timeout = TIMEOUTS.schedule(
                this::finishTimeout,
                timeoutMillis,
                TimeUnit.MILLISECONDS
            );
        }

        @Override
        public void onSuccess(Result result) {
            if (!finishNormally()) return;
            delegate.onSuccess(result);
        }

        @Override
        public void onFailure(Failure failure) {
            if (!finishNormally()) return;
            delegate.onFailure(failure);
        }

        @Override
        public void onCancellationRequested(Runnable cleanup) {
            if (cleanup == null) return;
            boolean runImmediately = false;
            synchronized (this) {
                if (timedOut) runImmediately = true;
                else if (!finished) cleanupHandlers.add(cleanup);
            }
            if (runImmediately) runCleanup(cleanup);
        }

        private boolean finishNormally() {
            synchronized (this) {
                if (finished) return false;
                finished = true;
                cleanupHandlers.clear();
            }
            timeout.cancel(false);
            return true;
        }

        private void finishTimeout() {
            List<Runnable> cleanup;
            synchronized (this) {
                if (finished) return;
                finished = true;
                timedOut = true;
                cleanup = new ArrayList<>(cleanupHandlers);
                cleanupHandlers.clear();
            }
            for (Runnable handler : cleanup) runCleanup(handler);
            delegate.onFailure(new Failure(
                "operation_timeout",
                "CI360 operation did not complete within 30 seconds.",
                null
            ));
        }

        private static void runCleanup(Runnable cleanup) {
            try {
                cleanup.run();
            } catch (RuntimeException ignored) {
                // Cleanup is best-effort and must never replace the timeout result.
            }
        }
    }

    private String validateSemantics(
        GeneratedCI360AndroidOperations.Action action,
        Map<String, Object> inputs
    ) {
        if (action == GeneratedCI360AndroidOperations.Action.SDK_CONTENT_PRESENT) {
            Object presentation = inputs.get("presentation");
            if (!"inline".equals(presentation) && !"interstitial".equals(presentation)) {
                return "presentation must be inline or interstitial.";
            }
        }
        if (action == GeneratedCI360AndroidOperations.Action.SDK_SPOT_SIGNAL) {
            Object signal = inputs.get("signal");
            if (!"click".equals(signal) && !"viewable".equals(signal)) {
                return "signal must be click or viewable.";
            }
            boolean hasTaskId = nonBlank(inputs.get("taskId"));
            boolean hasCreativeId = nonBlank(inputs.get("creativeId"));
            if (hasTaskId != hasCreativeId) {
                return "taskId and creativeId must be supplied together.";
            }
            if (
                (nonBlank(inputs.get("recGroup")) ||
                 nonBlank(inputs.get("requestId"))) &&
                !hasTaskId
            ) {
                return "recGroup and requestId require taskId and creativeId.";
            }
        }
        if (action == GeneratedCI360AndroidOperations.Action.SDK_PAGE_TRACK) {
            String uri = String.valueOf(inputs.get("uri"));
            if (!uri.equals(uri.trim()) || uri.matches(".*[\\r\\n\\t].*")) {
                return "uri must be a trimmed single-line value.";
            }
        }
        if (action == GeneratedCI360AndroidOperations.Action.SDK_EVENT_CART_SEND) {
            Map<?, ?> cart = (Map<?, ?>) inputs.get("cartItem");
            if (cart.isEmpty()) return "cartItem must contain at least one field.";
        }
        if (
            action == GeneratedCI360AndroidOperations.Action.SSE_EVENT_VISITOR_SEND ||
            action == GeneratedCI360AndroidOperations.Action.SSE_EVENT_KNOWN_USER_SEND
        ) {
            Object events = inputs.get("events");
            if (events instanceof java.util.List) {
                java.util.List<?> list = (java.util.List<?>) events;
                if (list.size() > 15) return "events accepts at most 15 items.";
                for (Object event : list) {
                    if (!(event instanceof Map)) return "events items must be objects.";
                    Map<?, ?> fields = (Map<?, ?>) event;
                    if (
                        !nonBlank(fields.get("eventName")) ||
                        !nonBlank(fields.get("channel")) ||
                        !nonBlank(fields.get("uri"))
                    ) {
                        return "each event requires eventName, channel and uri.";
                    }
                    Object channel = fields.get("channel");
                    if (!"web".equals(channel) && !"mobile".equals(channel)) {
                        return "event channel must be web or mobile.";
                    }
                }
            }
        }
        return null;
    }

    private boolean nonBlank(Object value) {
        return value instanceof String && !((String) value).trim().isEmpty();
    }

    public static Set<String> supportedOperations() {
        return GeneratedCI360AndroidOperations.supportedOperations();
    }

    private void dispatch(
        GeneratedCI360AndroidOperations.Action action,
        Map<String, Object> inputs,
        Callback callback
    ) {
        switch (action) {
            case SDK_INITIALIZE: adapter.initialize(inputs, callback); return;
            case SDK_SHUTDOWN: adapter.shutdown(inputs, callback); return;
            case SDK_IDENTITY_ATTACH: adapter.attachIdentity(inputs, callback); return;
            case SDK_IDENTITY_DETACH:
                adapter.detachIdentity(inputs, false, callback); return;
            case SDK_IDENTITY_DETACH_AND_REINITIALIZE:
                adapter.detachIdentity(inputs, true, callback); return;
            case SDK_SESSION_RESTART: adapter.restartSession(inputs, callback); return;
            case SDK_DEVICE_ID_RESET: adapter.resetDeviceId(inputs, callback); return;
            case SDK_DIAGNOSTICS_READ: adapter.readDiagnostics(inputs, callback); return;
            case SDK_EVENT_SEND: adapter.sendEvent(inputs, false, callback); return;
            case SDK_PAGE_TRACK: adapter.trackPage(inputs, callback); return;
            case SDK_EVENT_CART_SEND: adapter.sendEvent(inputs, true, callback); return;
            case SDK_CONTENT_LOAD: adapter.loadContent(inputs, callback); return;
            case SDK_CONTENT_PRESENT: adapter.presentContent(inputs, callback); return;
            case SDK_SPOT_SIGNAL: adapter.signalSpot(inputs, callback); return;
            case SDK_MESSAGING_REGISTER: adapter.registerMessaging(inputs, callback); return;
            case DEVICE_LOCATION_PERMISSIONS:
                adapter.readLocationPermissions(inputs, callback); return;
            case SDK_LOCATION_MONITOR: adapter.monitorLocation(inputs, callback); return;
            case STORAGE_TENANT_MANAGE: adapter.manageTenant(inputs, callback); return;
            case STORAGE_SPOT_DEFINITIONS_MANAGE:
                adapter.manageSpotDefinitions(inputs, callback); return;
            case STORAGE_DEBUG_LOG_MANAGE: adapter.manageDebugLog(inputs, callback); return;
            case STORAGE_NOTIFICATIONS_MANAGE:
                adapter.manageNotifications(inputs, callback); return;
            case SSE_VISITOR_INITIALIZE: adapter.initializeVisitor(inputs, callback); return;
            case SSE_EVENT_VISITOR_SEND: adapter.sendVisitorEvent(inputs, callback); return;
            case SSE_EVENT_KNOWN_USER_SEND:
                adapter.sendKnownUserEvent(inputs, callback); return;
            case SSE_IDENTITY_ATTACH: adapter.attachServerIdentity(inputs, callback); return;
            case SSE_IDENTITY_DETACH: adapter.detachServerIdentity(inputs, callback); return;
            case SSE_CONTENT_FETCH: adapter.fetchServerContent(inputs, callback); return;
            default:
                callback.onFailure(new Failure(
                    "unsupported_action",
                    "No Android adapter dispatch for " + action + ".",
                    null
                ));
        }
    }

    private Callback outcomeCallback(
        GeneratedCI360AndroidOperations.Action action,
        Callback callback
    ) {
        final Outcome outcome = outcomeFor(action);
        return new Callback() {
            @Override
            public void onSuccess(Result result) {
                callback.onSuccess(new Result(outcome, result.values()));
            }

            @Override
            public void onFailure(Failure failure) {
                callback.onFailure(failure);
            }
        };
    }

    private Outcome outcomeFor(GeneratedCI360AndroidOperations.Action action) {
        switch (action) {
            case SDK_EVENT_SEND:
            case SDK_EVENT_CART_SEND:
            case SDK_SPOT_SIGNAL:
                return Outcome.QUEUED;
            case SDK_PAGE_TRACK:
                return Outcome.INVOKED;
            case SDK_CONTENT_PRESENT:
            case SDK_LOCATION_MONITOR:
            case SDK_MESSAGING_REGISTER:
            case DEVICE_LOCATION_PERMISSIONS:
                return Outcome.REQUESTED;
            default:
                return Outcome.COMPLETED;
        }
    }
}
