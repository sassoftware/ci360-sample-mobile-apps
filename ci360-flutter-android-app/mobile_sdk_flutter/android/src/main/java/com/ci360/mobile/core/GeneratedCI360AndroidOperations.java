// Generated from shared/contracts/operation-catalog.json by
// tools/generate_mobile_assets.py. Do not edit.
package com.ci360.mobile.core;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

public final class GeneratedCI360AndroidOperations {
    public enum Action {
        SDK_INITIALIZE,
        SDK_SHUTDOWN,
        SDK_IDENTITY_ATTACH,
        SDK_IDENTITY_DETACH,
        SDK_IDENTITY_DETACH_AND_REINITIALIZE,
        SDK_SESSION_RESTART,
        SDK_DEVICE_ID_RESET,
        SDK_DIAGNOSTICS_READ,
        SDK_EVENT_SEND,
        SDK_PAGE_TRACK,
        SDK_EVENT_CART_SEND,
        SDK_CONTENT_LOAD,
        SDK_CONTENT_PRESENT,
        SDK_SPOT_SIGNAL,
        SDK_MESSAGING_REGISTER,
        DEVICE_LOCATION_PERMISSIONS,
        SDK_LOCATION_MONITOR,
        STORAGE_TENANT_MANAGE,
        STORAGE_SPOT_DEFINITIONS_MANAGE,
        STORAGE_DEBUG_LOG_MANAGE,
        STORAGE_NOTIFICATIONS_MANAGE,
        SSE_VISITOR_INITIALIZE,
        SSE_EVENT_VISITOR_SEND,
        SSE_EVENT_KNOWN_USER_SEND,
        SSE_IDENTITY_ATTACH,
        SSE_IDENTITY_DETACH,
        SSE_CONTENT_FETCH
    }

    private static final Map<String, Action> OPERATIONS = create();

    private GeneratedCI360AndroidOperations() {}

    public static Action actionFor(String operation) {
        return OPERATIONS.get(operation);
    }

    public static Set<String> supportedOperations() {
        return Collections.unmodifiableSet(OPERATIONS.keySet());
    }

    public static String validate(Action action, Map<String, Object> inputs) {
        if (action == null) return "Unknown canonical operation.";
        switch (action) {
            case SDK_INITIALIZE:
                return validateInputs(inputs, new String[]{}, new String[][]{{"tenant", "object"}});
            case SDK_SHUTDOWN:
                return validateInputs(inputs, new String[]{}, new String[][]{});
            case SDK_IDENTITY_ATTACH:
                return validateInputs(inputs, new String[]{"identityType", "identityValue"}, new String[][]{{"identityType", "string"}, {"identityValue", "string"}});
            case SDK_IDENTITY_DETACH:
                return validateInputs(inputs, new String[]{}, new String[][]{});
            case SDK_IDENTITY_DETACH_AND_REINITIALIZE:
                return validateInputs(inputs, new String[]{}, new String[][]{});
            case SDK_SESSION_RESTART:
                return validateInputs(inputs, new String[]{}, new String[][]{});
            case SDK_DEVICE_ID_RESET:
                return validateInputs(inputs, new String[]{}, new String[][]{});
            case SDK_DIAGNOSTICS_READ:
                return validateInputs(inputs, new String[]{}, new String[][]{});
            case SDK_EVENT_SEND:
                return validateInputs(inputs, new String[]{"eventName", "attributes"}, new String[][]{{"eventName", "string"}, {"attributes", "object"}});
            case SDK_PAGE_TRACK:
                return validateInputs(inputs, new String[]{"uri"}, new String[][]{{"uri", "string"}});
            case SDK_EVENT_CART_SEND:
                return validateInputs(inputs, new String[]{"eventName", "attributes", "cartItem"}, new String[][]{{"eventName", "string"}, {"attributes", "object"}, {"cartItem", "object"}});
            case SDK_CONTENT_LOAD:
                return validateInputs(inputs, new String[]{"spotId"}, new String[][]{{"spotId", "string"}, {"attributes", "object"}});
            case SDK_CONTENT_PRESENT:
                return validateInputs(inputs, new String[]{"spotId", "presentation"}, new String[][]{{"spotId", "string"}, {"presentation", "string"}});
            case SDK_SPOT_SIGNAL:
                return validateInputs(inputs, new String[]{"spotId", "signal"}, new String[][]{{"spotId", "string"}, {"signal", "string"}, {"taskId", "string"}, {"creativeId", "string"}, {"recGroup", "string"}, {"requestId", "string"}});
            case SDK_MESSAGING_REGISTER:
                return validateInputs(inputs, new String[]{"deviceToken"}, new String[][]{{"deviceToken", "string"}});
            case DEVICE_LOCATION_PERMISSIONS:
                return validateInputs(inputs, new String[]{}, new String[][]{{"request", "boolean"}});
            case SDK_LOCATION_MONITOR:
                return validateInputs(inputs, new String[]{"enabled"}, new String[][]{{"enabled", "boolean"}});
            case STORAGE_TENANT_MANAGE:
                return validateInputs(inputs, new String[]{"command"}, new String[][]{{"command", "string"}, {"tenant", "object"}, {"tenants", "array"}});
            case STORAGE_SPOT_DEFINITIONS_MANAGE:
                return validateInputs(inputs, new String[]{"command"}, new String[][]{{"command", "string"}, {"definitions", "object"}});
            case STORAGE_DEBUG_LOG_MANAGE:
                return validateInputs(inputs, new String[]{"command"}, new String[][]{{"command", "string"}, {"filter", "string"}});
            case STORAGE_NOTIFICATIONS_MANAGE:
                return validateInputs(inputs, new String[]{"command"}, new String[][]{{"command", "string"}});
            case SSE_VISITOR_INITIALIZE:
                return validateInputs(inputs, new String[]{"gatewayHost", "externalTenantId", "bearerToken"}, new String[][]{{"gatewayHost", "string"}, {"externalTenantId", "string"}, {"bearerToken", "string"}});
            case SSE_EVENT_VISITOR_SEND:
                return validateInputs(inputs, new String[]{"gatewayHost", "externalTenantId", "bearerToken", "visitorId", "events"}, new String[][]{{"gatewayHost", "string"}, {"externalTenantId", "string"}, {"bearerToken", "string"}, {"visitorId", "string"}, {"events", "array"}});
            case SSE_EVENT_KNOWN_USER_SEND:
                return validateInputs(inputs, new String[]{"gatewayHost", "externalTenantId", "bearerToken", "identityType", "identityValue", "events"}, new String[][]{{"gatewayHost", "string"}, {"externalTenantId", "string"}, {"bearerToken", "string"}, {"identityType", "string"}, {"identityValue", "string"}, {"events", "array"}});
            case SSE_IDENTITY_ATTACH:
                return validateInputs(inputs, new String[]{"gatewayHost", "externalTenantId", "bearerToken", "visitorId", "identityType", "identityValue"}, new String[][]{{"gatewayHost", "string"}, {"externalTenantId", "string"}, {"bearerToken", "string"}, {"visitorId", "string"}, {"identityType", "string"}, {"identityValue", "string"}});
            case SSE_IDENTITY_DETACH:
                return validateInputs(inputs, new String[]{"gatewayHost", "externalTenantId", "bearerToken", "visitorId"}, new String[][]{{"gatewayHost", "string"}, {"externalTenantId", "string"}, {"bearerToken", "string"}, {"visitorId", "string"}});
            case SSE_CONTENT_FETCH:
                return validateInputs(inputs, new String[]{"gatewayHost", "externalTenantId", "bearerToken", "identityType", "identityValue", "spotId"}, new String[][]{{"gatewayHost", "string"}, {"externalTenantId", "string"}, {"bearerToken", "string"}, {"identityType", "string"}, {"identityValue", "string"}, {"spotId", "string"}});
            default: return "Unsupported canonical action.";
        }
    }

    private static String validateInputs(
        Map<String, Object> inputs,
        String[] required,
        String[][] types
    ) {
        for (String name : required) {
            Object value = inputs.get(name);
            if (value == null ||
                (value instanceof String && ((String) value).trim().isEmpty()) ||
                (value instanceof java.util.Collection && ((java.util.Collection<?>) value).isEmpty())) {
                return name + " is required.";
            }
        }
        for (String[] field : types) {
            Object value = inputs.get(field[0]);
            if (value != null && !matchesType(value, field[1])) {
                return field[0] + " must be " + field[1] + ".";
            }
        }
        return null;
    }

    private static boolean matchesType(Object value, String type) {
        if ("string".equals(type)) return value instanceof String;
        if ("object".equals(type)) return value instanceof Map;
        if ("array".equals(type)) return value instanceof java.util.List;
        if ("boolean".equals(type)) return value instanceof Boolean;
        if ("integer".equals(type)) return value instanceof Number;
        return true;
    }

    private static Map<String, Action> create() {
        Map<String, Action> operations = new LinkedHashMap<>();
        operations.put("sdk.initialize", Action.SDK_INITIALIZE);
        operations.put("sdk.shutdown", Action.SDK_SHUTDOWN);
        operations.put("sdk.identity.attach", Action.SDK_IDENTITY_ATTACH);
        operations.put("sdk.identity.detach", Action.SDK_IDENTITY_DETACH);
        operations.put("sdk.identity.detach-and-reinitialize", Action.SDK_IDENTITY_DETACH_AND_REINITIALIZE);
        operations.put("sdk.session.restart", Action.SDK_SESSION_RESTART);
        operations.put("sdk.device-id.reset", Action.SDK_DEVICE_ID_RESET);
        operations.put("sdk.diagnostics.read", Action.SDK_DIAGNOSTICS_READ);
        operations.put("sdk.event.send", Action.SDK_EVENT_SEND);
        operations.put("sdk.page.track", Action.SDK_PAGE_TRACK);
        operations.put("sdk.event.cart.send", Action.SDK_EVENT_CART_SEND);
        operations.put("sdk.content.load", Action.SDK_CONTENT_LOAD);
        operations.put("sdk.content.present", Action.SDK_CONTENT_PRESENT);
        operations.put("sdk.spot.signal", Action.SDK_SPOT_SIGNAL);
        operations.put("sdk.messaging.register", Action.SDK_MESSAGING_REGISTER);
        operations.put("device.location.permissions", Action.DEVICE_LOCATION_PERMISSIONS);
        operations.put("sdk.location.monitor", Action.SDK_LOCATION_MONITOR);
        operations.put("storage.tenant.manage", Action.STORAGE_TENANT_MANAGE);
        operations.put("storage.spot-definitions.manage", Action.STORAGE_SPOT_DEFINITIONS_MANAGE);
        operations.put("storage.debug-log.manage", Action.STORAGE_DEBUG_LOG_MANAGE);
        operations.put("storage.notifications.manage", Action.STORAGE_NOTIFICATIONS_MANAGE);
        operations.put("sse.visitor.initialize", Action.SSE_VISITOR_INITIALIZE);
        operations.put("sse.event.visitor.send", Action.SSE_EVENT_VISITOR_SEND);
        operations.put("sse.event.known-user.send", Action.SSE_EVENT_KNOWN_USER_SEND);
        operations.put("sse.identity.attach", Action.SSE_IDENTITY_ATTACH);
        operations.put("sse.identity.detach", Action.SSE_IDENTITY_DETACH);
        operations.put("sse.content.fetch", Action.SSE_CONTENT_FETCH);
        return operations;
    }
}
