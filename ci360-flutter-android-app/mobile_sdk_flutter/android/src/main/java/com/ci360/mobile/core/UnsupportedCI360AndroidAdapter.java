package com.ci360.mobile.core;

import java.util.Map;

/**
 * Honest base for host adapters. A runtime must override an effect before it can claim support.
 */
public abstract class UnsupportedCI360AndroidAdapter
    implements CI360AndroidExecutor.Adapter {

    protected void unsupported(String effect, CI360AndroidExecutor.Callback callback) {
        callback.onFailure(new CI360AndroidExecutor.Failure(
            "unsupported_runtime_effect",
            "This Android host has not supplied the '" + effect + "' effect.",
            null
        ));
    }

    @Override public void initialize(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("initialize", c); }
    @Override public void shutdown(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("shutdown", c); }
    @Override public void attachIdentity(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("attachIdentity", c); }
    @Override public void detachIdentity(Map<String, Object> i, boolean r, CI360AndroidExecutor.Callback c) { unsupported("detachIdentity", c); }
    @Override public void restartSession(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("restartSession", c); }
    @Override public void resetDeviceId(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("resetDeviceId", c); }
    @Override public void readDiagnostics(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("readDiagnostics", c); }
    @Override public void sendEvent(Map<String, Object> i, boolean cart, CI360AndroidExecutor.Callback c) { unsupported("sendEvent", c); }
    @Override public void trackPage(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("trackPage", c); }
    @Override public void loadContent(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("loadContent", c); }
    @Override public void presentContent(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("presentContent", c); }
    @Override public void signalSpot(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("signalSpot", c); }
    @Override public void registerMessaging(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("registerMessaging", c); }
    @Override public void readLocationPermissions(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("readLocationPermissions", c); }
    @Override public void monitorLocation(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("monitorLocation", c); }
    @Override public void manageTenant(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("manageTenant", c); }
    @Override public void manageSpotDefinitions(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("manageSpotDefinitions", c); }
    @Override public void manageDebugLog(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("manageDebugLog", c); }
    @Override public void manageNotifications(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("manageNotifications", c); }
    @Override public void initializeVisitor(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("initializeVisitor", c); }
    @Override public void sendVisitorEvent(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("sendVisitorEvent", c); }
    @Override public void sendKnownUserEvent(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("sendKnownUserEvent", c); }
    @Override public void attachServerIdentity(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("attachServerIdentity", c); }
    @Override public void detachServerIdentity(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("detachServerIdentity", c); }
    @Override public void fetchServerContent(Map<String, Object> i, CI360AndroidExecutor.Callback c) { unsupported("fetchServerContent", c); }
}
