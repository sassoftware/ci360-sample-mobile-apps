package com.ci360.mobile.core;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import com.sas.mkt.mobile.sdk.SASCollector;
import com.sas.mkt.mobile.sdk.SASCollectorEvent;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import org.json.JSONTokener;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.LinkedHashMap;
import java.util.Map;

/** Common SASCollector, storage, permission and server effects for every Android host. */
public final class SASCollectorCI360AndroidAdapter extends UnsupportedCI360AndroidAdapter {
  public interface RuntimeHost {
    void manageTenant(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback);
    void manageSpotDefinitions(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback);
    void manageDebugLog(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback);
    void manageNotifications(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback);
    void presentContent(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback);
    void readActiveConfiguration(CI360AndroidExecutor.Callback callback);
    void writeDisabledState(
      boolean disabled,
      CI360AndroidExecutor.Callback callback
    );
  }

  private final Context context;
  private final RuntimeHost runtimeHost;
  private volatile Activity activity;

  public SASCollectorCI360AndroidAdapter(Context context, RuntimeHost runtimeHost) {
    this.context = context.getApplicationContext();
    if (runtimeHost == null) throw new IllegalArgumentException("runtimeHost is required");
    this.runtimeHost = runtimeHost;
  }

  public void setActivity(Activity activity) {
    this.activity = activity;
  }

  @Override
  public void initialize(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    Object tenant = inputs.get("tenant");
    if (tenant instanceof Map && !((Map<?, ?>) tenant).isEmpty()) {
      Map<String, Object> persistence = new LinkedHashMap<>();
      persistence.put("command", "save");
      persistence.put("tenant", tenant);
      runtimeHost.manageTenant(persistence, new CI360AndroidExecutor.Callback() {
        @Override public void onSuccess(CI360AndroidExecutor.Result result) {
          initializeActiveConfiguration(result.values(), callback);
        }
        @Override public void onFailure(CI360AndroidExecutor.Failure failure) {
          callback.onFailure(failure);
        }
      });
      return;
    }
    initializeActiveConfiguration(Collections.emptyMap(), callback);
  }

  private void initializeActiveConfiguration(
    Map<String, Object> tenantState,
    CI360AndroidExecutor.Callback callback
  ) {
    runtimeHost.readActiveConfiguration(new CI360AndroidExecutor.Callback() {
      @Override public void onSuccess(CI360AndroidExecutor.Result result) {
        applyConfiguration(result.values());
        SASCollector.getInstance().initialize(context);
        runtimeHost.writeDisabledState(false, new CI360AndroidExecutor.Callback() {
          @Override public void onSuccess(CI360AndroidExecutor.Result result) {
            if (!Boolean.FALSE.equals(result.values().get("disabled"))) {
              failure(callback, "Runtime host did not confirm the enabled SDK state.");
              return;
            }
            Map<String, Object> values = new LinkedHashMap<>(tenantState);
            values.put("success", true);
            callback.onSuccess(CI360AndroidExecutor.Result.completed(values));
          }
          @Override public void onFailure(CI360AndroidExecutor.Failure failure) {
            callback.onFailure(failure);
          }
        });
      }
      @Override public void onFailure(CI360AndroidExecutor.Failure failure) {
        callback.onFailure(failure);
      }
    });
  }

  @Override
  public void shutdown(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    SASCollector.getInstance().shutdown();
    runtimeHost.writeDisabledState(true, new CI360AndroidExecutor.Callback() {
      @Override public void onSuccess(CI360AndroidExecutor.Result result) {
        if (!Boolean.TRUE.equals(result.values().get("disabled"))) {
          failure(callback, "Runtime host did not confirm the disabled SDK state.");
          return;
        }
        success(callback, "disabled", true);
      }
      @Override public void onFailure(CI360AndroidExecutor.Failure failure) {
        callback.onFailure(failure);
      }
    });
  }

  @Override
  public void restartSession(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    SASCollector.getInstance().shutdown();
    initialize(inputs, callback);
  }

  @Override
  public void resetDeviceId(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    SASCollector.getInstance().resetDeviceID();
    success(callback, "success", true);
  }

  @Override
  public void attachIdentity(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    String type = text(inputs, "identityType");
    String value = text(inputs, "identityValue");
    if (type.isEmpty() || value.isEmpty()) {
      failure(callback, "Identity Type and Identity Value are required.");
      return;
    }
    SASCollector.getInstance().identity(value, type, accepted -> {
      if (accepted) success(callback, "success", true);
      else failure(callback, "CI 360 identity attachment was rejected.");
    });
  }

  @Override
  public void detachIdentity(
    Map<String, Object> inputs,
    boolean reinitialize,
    CI360AndroidExecutor.Callback callback
  ) {
    SASCollector.DetachIdentityCallback handler = detached -> {
      if (!detached) {
        failure(callback, "CI 360 identity detachment was rejected.");
        return;
      }
      if (reinitialize) initialize(inputs, callback);
      else success(callback, "success", true);
    };
    if (reinitialize) SASCollector.getInstance().shutdownAndDetachIdentity(handler);
    else SASCollector.getInstance().detachIdentity(handler);
  }

  @Override
  public void sendEvent(
    Map<String, Object> inputs,
    boolean cart,
    CI360AndroidExecutor.Callback callback
  ) {
    String eventName = text(inputs, "eventName");
    if (eventName.isEmpty()) {
      failure(callback, "eventName is required.");
      return;
    }
    HashMap<String, String> attributes = stringMap(inputs.get("attributes"));
    if (cart) {
      SASCollectorEvent event = new SASCollectorEvent(eventName, attributes);
      event.addCartItem(stringMap(inputs.get("cartItem")));
      SASCollector.getInstance().addAppEvent(event);
    } else {
      SASCollector.getInstance().addAppEvent(eventName, attributes);
    }
    success(callback, "accepted", true);
  }

  @Override
  public void trackPage(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    SASCollector.getInstance().newPage(text(inputs, "uri"));
    success(callback);
  }

  @Override
  public void readDiagnostics(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    SASCollector collector = SASCollector.getInstance();
    Map<String, Object> sdkValues = new LinkedHashMap<>();
    sdkValues.put("appVersion", safe(collector.getApplicationVersion()));
    sdkValues.put("tenantId", safe(collector.getTenantID()));
    sdkValues.put("tagServer", safe(collector.getTagServer()));
    sdkValues.put("deviceId", safe(collector.getDeviceID()));
    sdkValues.put("ci360Id", safe(collector.getCi360Id()));
    sdkValues.put("sessionId", safe(collector.getSessionID()));
    sdkValues.put("loadId", safe(collector.getLoadID()));
    runtimeHost.readActiveConfiguration(new CI360AndroidExecutor.Callback() {
      @Override public void onSuccess(CI360AndroidExecutor.Result result) {
        callback.onSuccess(CI360AndroidExecutor.Result.completed(
          CI360DiagnosticsValues.merge(sdkValues, result.values())
        ));
      }
      @Override public void onFailure(CI360AndroidExecutor.Failure failure) {
        callback.onFailure(failure);
      }
    });
  }

  @Override
  public void monitorLocation(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    boolean enabled = Boolean.TRUE.equals(inputs.get("enabled"));
    if (enabled) SASCollector.getInstance().startMonitoringLocation();
    else SASCollector.getInstance().disableLocationMonitoring();
    success(callback, "enabled", enabled);
  }

  @Override
  public void registerMessaging(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    String token = text(inputs, "deviceToken");
    if (token.isEmpty()) {
      failure(callback, "Device Token is required.");
      return;
    }
    SASCollector.getInstance().registerForMobileMessages(token, registered -> {
      if (registered) success(callback, "registered", true);
      else failure(callback, "CI 360 rejected the mobile message token.");
    });
  }

  @Override
  public void loadContent(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    String spotId = text(inputs, "spotId");
    if (spotId.isEmpty()) {
      failure(callback, "Spot ID is required.");
      return;
    }
    SASCollector.SpotDataCallbackWithIds spotCallback =
      new SASCollector.SpotDataCallbackWithIds() {
      @Override public void data(
        String id,
        String content,
        String taskId,
        String creativeId,
        String recGroup
      ) {
        Map<String, Object> values = new LinkedHashMap<>();
        values.put("content", safe(content));
        values.put("spotId", safe(id));
        values.put("taskId", safe(taskId));
        values.put("creativeId", safe(creativeId));
        values.put("recGroup", safe(recGroup));
        values.put("requestId", "");
        callback.onSuccess(CI360AndroidExecutor.Result.completed(values));
      }
      @Override public void noData(String id) {
        SASCollectorCI360AndroidAdapter.failure(
          callback,
          "No content returned for spot '" + id + "'."
        );
      }
      @Override public void failure(String id, int code, String message) {
        SASCollectorCI360AndroidAdapter.failure(
          callback,
          code + ": " + message
        );
      }
    };
    HashMap<String, String> attributes = stringMap(inputs.get("attributes"));
    if (attributes.isEmpty()) SASCollector.getInstance().loadSpotData(spotId, spotCallback);
    else SASCollector.getInstance().loadSpotData(spotId, attributes, spotCallback);
  }

  @Override
  public void presentContent(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    runtimeHost.presentContent(inputs, callback);
  }

  @Override
  public void signalSpot(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    String spotId = text(inputs, "spotId");
    String taskId = text(inputs, "taskId");
    String creativeId = text(inputs, "creativeId");
    String recGroup = text(inputs, "recGroup");
    String requestId = text(inputs, "requestId");
    SASCollector collector = SASCollector.getInstance();
    if ("click".equals(text(inputs, "signal"))) {
      if (!requestId.isEmpty()) {
        collector.registerSpotClicked(spotId, taskId, creativeId, null, requestId);
      } else if (!recGroup.isEmpty()) {
        collector.registerSpotClicked(spotId, taskId, creativeId, recGroup);
      } else if (!taskId.isEmpty()) {
        collector.registerSpotClicked(spotId, taskId, creativeId);
      } else collector.registerSpotClicked(spotId);
    } else {
      if (!requestId.isEmpty()) {
        collector.registerSpotViewable(spotId, taskId, creativeId, null, requestId);
      } else if (!recGroup.isEmpty()) {
        collector.registerSpotViewable(spotId, taskId, creativeId, recGroup);
      } else if (!taskId.isEmpty()) {
        collector.registerSpotViewable(spotId, taskId, creativeId);
      } else collector.registerSpotViewable(spotId);
    }
    success(callback, "signalled", true);
  }

  @Override
  public void readLocationPermissions(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    boolean request = Boolean.TRUE.equals(inputs.get("request"));
    Activity current = activity;
    if (request && current != null) {
      boolean foregroundGranted =
        context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
          PackageManager.PERMISSION_GRANTED;
      if (
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
        foregroundGranted &&
        context.checkSelfPermission(Manifest.permission.ACCESS_BACKGROUND_LOCATION) !=
          PackageManager.PERMISSION_GRANTED
      ) {
        current.requestPermissions(
          new String[] { Manifest.permission.ACCESS_BACKGROUND_LOCATION },
          362
        );
      } else if (!foregroundGranted) {
        current.requestPermissions(
          new String[] {
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION
          },
          361
        );
      }
    }
    Map<String, Object> values = new LinkedHashMap<>();
    values.put("fineLocation", permission(Manifest.permission.ACCESS_FINE_LOCATION));
    values.put("coarseLocation", permission(Manifest.permission.ACCESS_COARSE_LOCATION));
    values.put(
      "background",
      Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        ? permission(Manifest.permission.ACCESS_BACKGROUND_LOCATION)
        : "unavailable"
    );
    callback.onSuccess(CI360AndroidExecutor.Result.completed(values));
  }

  @Override
  public void manageTenant(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    runtimeHost.manageTenant(inputs, callback);
  }

  @Override
  public void manageSpotDefinitions(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    runtimeHost.manageSpotDefinitions(inputs, callback);
  }

  @Override
  public void manageDebugLog(Map<String, Object> inputs, CI360AndroidExecutor.Callback callback) {
    runtimeHost.manageDebugLog(inputs, callback);
  }

  @Override
  public void manageNotifications(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    runtimeHost.manageNotifications(inputs, callback);
  }

  @Override
  public void initializeVisitor(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    server(callback, () -> {
      HttpResult response = request("GET", visitorUrl(inputs), inputs, null, null);
      Map<String, Object> values = response.values();
      try {
        values.put("visitorId", new JSONObject(response.body).optString("visitorId", ""));
      } catch (JSONException ignored) {
        values.put("visitorId", "");
      }
      return values;
    });
  }

  @Override
  public void sendVisitorEvent(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    server(callback, () -> request(
      "POST",
      eventsUrl(inputs, text(inputs, "visitorId")),
      inputs,
      ndjson(inputs.get("events")),
      "application/x-ndjson"
    ).values());
  }

  @Override
  public void sendKnownUserEvent(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    server(callback, () -> request(
      "POST",
      eventsUrl(
        inputs,
        "id_type=" + segment(text(inputs, "identityType")) +
          "/id_value=" + segment(text(inputs, "identityValue"))
      ),
      inputs,
      ndjson(inputs.get("events")),
      "application/x-ndjson"
    ).values());
  }

  @Override
  public void attachServerIdentity(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    server(callback, () -> request(
      "POST",
      identityUrl(inputs, true),
      inputs,
      "{}",
      "application/json"
    ).values());
  }

  @Override
  public void detachServerIdentity(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    server(callback, () -> request(
      "DELETE", identityUrl(inputs, false), inputs, null, null
    ).values());
  }

  @Override
  public void fetchServerContent(
    Map<String, Object> inputs,
    CI360AndroidExecutor.Callback callback
  ) {
    server(callback, () -> {
      HttpResult response = request(
        "GET",
        gateway(inputs) + "/t/content/" + segment(text(inputs, "externalTenantId")) +
          "/id_type=" + segment(text(inputs, "identityType")) +
          "/id_value=" + segment(text(inputs, "identityValue")) +
          "/spotkey=" + segment(text(inputs, "spotId")),
        inputs,
        null,
        null
      );
      Map<String, Object> values = response.values();
      values.putAll(contentMetadata(response.body));
      return values;
    });
  }

  private static Map<String, Object> contentMetadata(String body) {
    Map<String, Object> values = new LinkedHashMap<>();
    values.put("content", "");
    values.put("taskId", "");
    values.put("creativeId", "");
    values.put("recGroup", "");
    values.put("requestId", "");
    if (body == null || body.trim().isEmpty()) return values;
    try {
      Object decoded = new JSONTokener(body).nextValue();
      JSONObject root = decoded instanceof JSONObject ? (JSONObject) decoded : null;
      JSONObject spot = firstObject(decoded);
      if (root != null) {
        JSONArray spots = root.optJSONArray("spots");
        if (spots != null && spots.length() > 0) {
          JSONObject nested = spots.optJSONObject(0);
          if (nested != null) spot = nested;
        }
      }
      values.put("content", jsonText(spot, root, "content"));
      values.put(
        "taskId",
        jsonText(spot, root, "taskId", "taskID", "task_id")
      );
      values.put(
        "creativeId",
        jsonText(spot, root, "creativeId", "creativeID", "creative_id")
      );
      values.put(
        "recGroup",
        jsonText(
          spot,
          root,
          "recGroup",
          "rec_group",
          "channelType",
          "channel_type"
        )
      );
      values.put(
        "requestId",
        jsonText(spot, root, "requestId", "requestID", "request_id")
      );
    } catch (JSONException ignored) {
      values.put("content", body);
    }
    return values;
  }

  private static JSONObject firstObject(Object decoded) {
    if (decoded instanceof JSONObject) return (JSONObject) decoded;
    if (decoded instanceof JSONArray) {
      return ((JSONArray) decoded).optJSONObject(0);
    }
    return null;
  }

  private static String jsonText(
    JSONObject primary,
    JSONObject fallback,
    String... keys
  ) {
    for (JSONObject object : new JSONObject[] { primary, fallback }) {
      if (object == null) continue;
      for (String key : keys) {
        Object value = object.opt(key);
        if (value != null && value != JSONObject.NULL) return String.valueOf(value);
      }
    }
    return "";
  }

  private String permission(String name) {
    return context.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED
      ? "granted"
      : "denied";
  }

  private void applyConfiguration(Map<String, Object> configuration) {
    String appVersion = value(configuration, "appVersion");
    String tenantId = value(configuration, "tenantId");
    String appId = value(configuration, "appId");
    String tagServer = value(configuration, "tagServer");
    if (!appVersion.isEmpty()) SASCollector.getInstance().setApplicationVersion(appVersion);
    if (!tenantId.isEmpty()) SASCollector.getInstance().setTenantID(tenantId);
    if (!appId.isEmpty()) SASCollector.getInstance().setApplicationID(appId);
    if (!tagServer.isEmpty()) SASCollector.getInstance().setTagServer(mobileTagServer(tagServer));
  }

  /** The SDK alone receives the /t/mobile endpoint; runtime storage keeps its base URL. */
  private static String mobileTagServer(String value) {
    String base = value.trim().replaceAll("/+$", "")
      .replaceFirst("(?i)(?:/t/mobile)+$", "");
    return base.isEmpty() ? base : base + "/t/mobile";
  }

  private String visitorUrl(Map<String, Object> inputs) {
    return gateway(inputs) + "/t/events/i/" +
      segment(text(inputs, "externalTenantId"));
  }

  private String eventsUrl(Map<String, Object> inputs, String suffix) {
    return gateway(inputs) + "/t/events/e/" +
      segment(text(inputs, "externalTenantId")) + "/" +
      (suffix.startsWith("id_type=") ? suffix : segment(suffix));
  }

  private String identityUrl(Map<String, Object> inputs, boolean includeIdentity) {
    String url = gateway(inputs) + "/t/events/d/" +
      segment(text(inputs, "externalTenantId")) + "/" +
      segment(text(inputs, "visitorId"));
    if (includeIdentity) {
      url += "/id_type=" + segment(text(inputs, "identityType")) +
        "/id_value=" + segment(text(inputs, "identityValue"));
    }
    return url;
  }

  private String gateway(Map<String, Object> inputs) {
    String gateway = text(inputs, "gatewayHost");
    if (gateway.isEmpty()) throw new IllegalArgumentException("External Gateway Host is required.");
    if (text(inputs, "externalTenantId").isEmpty()) {
      throw new IllegalArgumentException("External Tenant ID is required.");
    }
    if (text(inputs, "bearerToken").isEmpty()) {
      throw new IllegalArgumentException("Bearer Token is required.");
    }
    try {
      URL parsed = new URL(gateway);
      if (!"http".equals(parsed.getProtocol()) && !"https".equals(parsed.getProtocol())) {
        throw new IllegalArgumentException();
      }
    } catch (Exception exception) {
      throw new IllegalArgumentException("External Gateway Host must be an HTTP(S) URL.");
    }
    while (gateway.endsWith("/")) gateway = gateway.substring(0, gateway.length() - 1);
    return gateway;
  }

  private static String segment(String value) {
    try {
      return URLEncoder.encode(value.trim(), "UTF-8").replace("+", "%20");
    } catch (Exception exception) {
      throw new IllegalArgumentException("Could not encode server URL.", exception);
    }
  }

  private static String ndjson(Object raw) {
    if (raw instanceof String) return (String) raw;
    if (!(raw instanceof List)) return "";
    StringBuilder result = new StringBuilder();
    for (Object event : (List<?>) raw) {
      if (result.length() > 0) result.append('\n');
      result.append(event instanceof Map
        ? new JSONObject((Map<?, ?>) event).toString()
        : String.valueOf(event));
    }
    return result.toString();
  }

  private interface ServerWork {
    Map<String, Object> run() throws Exception;
  }

  private void server(CI360AndroidExecutor.Callback callback, ServerWork work) {
    Thread worker = new Thread(() -> {
      if (Thread.currentThread().isInterrupted()) return;
      try {
        Map<String, Object> values = work.run();
        post(() -> callback.onSuccess(CI360AndroidExecutor.Result.completed(values)));
      } catch (Exception exception) {
        post(() -> callback.onFailure(new CI360AndroidExecutor.Failure(
          "server_request_failed", exception.getMessage(), exception
        )));
      }
    }, "ci360-server-operation");
    callback.onCancellationRequested(worker::interrupt);
    worker.start();
  }

  private void post(Runnable work) {
    new Handler(Looper.getMainLooper()).post(work);
  }

  private HttpResult request(
    String method,
    String url,
    Map<String, Object> inputs,
    String body,
    String contentType
  ) throws Exception {
    HttpURLConnection connection = (HttpURLConnection) new URL(url).openConnection();
    try {
      connection.setRequestMethod(method);
      connection.setConnectTimeout(15_000);
      connection.setReadTimeout(20_000);
      connection.setRequestProperty(
        "Accept",
        url.contains("/t/content/")
          ? "application/json, text/html, */*"
          : "application/json"
      );
      connection.setRequestProperty(
        "Authorization",
        "Bearer " + text(inputs, "bearerToken")
      );
      if (body != null) {
        connection.setDoOutput(true);
        connection.setRequestProperty(
          "Content-Type",
          contentType == null ? "application/json" : contentType
        );
        connection.getOutputStream().write(body.getBytes(StandardCharsets.UTF_8));
      }
      int status = connection.getResponseCode();
      InputStream stream =
        status >= 200 && status < 300
          ? connection.getInputStream()
          : connection.getErrorStream();
      String responseBody = read(stream);
      if (status < 200 || status >= 300) {
        throw new IllegalStateException(
          "HTTP " + status + ": " +
            (responseBody.isEmpty() ? connection.getResponseMessage() : responseBody)
        );
      }
      return new HttpResult(status, safe(connection.getContentType()), responseBody);
    } finally {
      connection.disconnect();
    }
  }

  private static String read(InputStream stream) throws Exception {
    if (stream == null) return "";
    StringBuilder text = new StringBuilder();
    try (BufferedReader reader = new BufferedReader(new InputStreamReader(
      stream,
      StandardCharsets.UTF_8
    ))) {
      String line;
      while ((line = reader.readLine()) != null) {
        if (text.length() > 0) text.append('\n');
        text.append(line);
      }
    }
    return text.toString();
  }

  private static final class HttpResult {
    private final int status;
    private final String contentType;
    private final String body;

    private HttpResult(int status, String contentType, String body) {
      this.status = status;
      this.contentType = contentType;
      this.body = body;
    }

    private Map<String, Object> values() {
      Map<String, Object> values = new LinkedHashMap<>();
      values.put("status", status);
      values.put("contentType", contentType);
      values.put("body", body);
      return values;
    }
  }

  private static void success(CI360AndroidExecutor.Callback callback) {
    callback.onSuccess(CI360AndroidExecutor.Result.completed(Collections.emptyMap()));
  }

  private static void success(
    CI360AndroidExecutor.Callback callback,
    String key,
    Object value
  ) {
    callback.onSuccess(CI360AndroidExecutor.Result.completed(
      Collections.singletonMap(key, value)
    ));
  }

  private static void failure(CI360AndroidExecutor.Callback callback, String message) {
    callback.onFailure(new CI360AndroidExecutor.Failure(
      "platform_operation_failed", message, null
    ));
  }

  private static String text(Map<String, Object> inputs, String key) {
    Object value = inputs.get(key);
    return value == null ? "" : String.valueOf(value).trim();
  }

  private static String safe(String value) {
    return value == null ? "" : value;
  }

  private static String value(Map<String, Object> values, String key) {
    Object value = values.get(key);
    return value == null ? "" : String.valueOf(value).trim();
  }

  private static HashMap<String, String> stringMap(Object raw) {
    HashMap<String, String> values = new HashMap<>();
    if (!(raw instanceof Map)) return values;
    for (Map.Entry<?, ?> entry : ((Map<?, ?>) raw).entrySet()) {
      if (entry.getKey() != null && entry.getValue() != null) {
        values.put(String.valueOf(entry.getKey()), String.valueOf(entry.getValue()));
      }
    }
    return values;
  }
}
