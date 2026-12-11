package com.sas.SASIA.mobile_sdk_flutter;

import androidx.annotation.NonNull;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.text.TextUtils;
import android.util.Log;
import java.util.*;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.platform.PlatformViewRegistry;

import com.sas.SASIA.mobile_sdk_flutter.views.InterstitialAdViewFactory;
import com.sas.SASIA.mobile_sdk_flutter.views.InlineAdViewFactory;
import com.ci360.mobile.core.CI360AndroidExecutor;
import com.ci360.mobile.core.SASCollectorCI360AndroidAdapter;
import com.sas.mkt.mobile.sdk.SASCollector;
import com.sas.mkt.mobile.sdk.SASCollectorEvent;


/** MobileSdkFlutterPlugin */
public class MobileSdkFlutterPlugin implements FlutterPlugin, MethodCallHandler, ActivityAware {
  /// The MethodChannel that will the communication between Flutter and native Android
  ///
  /// This local reference serves to register the plugin with the Flutter Engine and unregister it
  /// when the Flutter Engine is detached from the Activity
  private MethodChannel channel;
  private Context context;
  private String runtimeTenantId;
  private String runtimeTagServer;
  private String runtimeAppId;
  private CI360AndroidExecutor canonicalExecutor;
  private SASCollectorCI360AndroidAdapter canonicalAdapter;

  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding flutterPluginBinding) {
    PlatformViewRegistry registry = flutterPluginBinding.getPlatformViewRegistry();
    BinaryMessenger messenger = flutterPluginBinding.getBinaryMessenger();
    registry.registerViewFactory(Constants.Inline_Ad_View, new InlineAdViewFactory(messenger));
    registry.registerViewFactory(Constants.Interstitial_Ad_View, new InterstitialAdViewFactory(messenger));

    channel = new MethodChannel(messenger, "mobile_sdk_flutter");
    channel.setMethodCallHandler(this);
    this.context = flutterPluginBinding.getApplicationContext();
    canonicalAdapter = new SASCollectorCI360AndroidAdapter(
      this.context,
      new FlutterRuntimeHost(channel)
    );
    canonicalExecutor = new CI360AndroidExecutor(canonicalAdapter);

    Log.d("onAttachedToEngine", "onAttachedToEngine is called");
    Log.d("Plugin", "onAttachedToEngine is called");
  }

  @Override
  public void onMethodCall(@NonNull MethodCall call, @NonNull Result result) {

    switch (call.method) {
      case "executeOperation":
        String operation = call.argument("operation");
        Map<String, Object> payload = call.argument("inputs");
        canonicalExecutor.execute(
          operation,
          payload,
          new CI360AndroidExecutor.Callback() {
            @Override
            public void onSuccess(CI360AndroidExecutor.Result operationResult) {
              new Handler(Looper.getMainLooper()).post(
                () -> result.success(operationResult.toWireMap())
              );
            }

            @Override
            public void onFailure(CI360AndroidExecutor.Failure failure) {
              new Handler(Looper.getMainLooper()).post(
                () -> result.error(failure.code(), failure.message(), null)
              );
            }
          }
        );
        return;
      case "getPlatformVersion":
        result.success("Android " + android.os.Build.VERSION.RELEASE);
        return;
      // LEGACY_COMPATIBILITY_TRANSPORT: public Dart compatibility methods
      // delegate overlapping behavior to executeOperation. These cases remain
      // only for old binaries and irreducible Android lifecycle hooks.
      case "newPage":
        SASCollector.getInstance().newPage(call.argument("uri"));
        result.success(null);
        return;
      case "addAppEvent":
        String eventKey = call.argument("eventKey");
        HashMap<String, String> data = call.argument("data");
        if (data == null) {
          SASCollectorEvent event = new SASCollectorEvent(eventKey);
          SASCollector.getInstance().addAppEvent(event);
        } else {
          System.out.println(eventKey);
          System.out.println(data.toString());

          SASCollector.getInstance().addAppEvent(eventKey, data);
        }
        result.success(null);
        return;
      case "sendCartEvent":
        String cartEventKey = call.argument("eventKey");
        HashMap<String, String> cartAttributes = call.argument("attributes");
        HashMap<String, String> cartItem = call.argument("cartItem");
        SASCollectorEvent cartEvent =
          new SASCollectorEvent(cartEventKey, cartAttributes);
        cartEvent.addCartItem(cartItem);
        SASCollector.getInstance().addAppEvent(cartEvent);
        result.success(null);
        return;
      case "identity":
        String value = call.argument("value");
        String type = call.argument("type");
        SASCollector.getInstance().identity(value, type, new SASCollector.IdentityCallback() {
          public void onComplete(boolean identityResult) {
            new Handler(Looper.getMainLooper()).post(new Runnable() {
              @Override
              public void run() {
                result.success(identityResult);
              }
            });
          }
        });
        return;
      case "detachIdentity":
        SASCollector.getInstance().detachIdentity(new SASCollector.DetachIdentityCallback() {
          @Override
          public void onComplete(boolean detachResult) {
            new Handler(Looper.getMainLooper()).post(new Runnable() {
              @Override
              public void run() {
                result.success(detachResult);
              }
            });

          }
        });
        return;
      case "registerForMobileMessages":
        String token = call.argument("token");
        SASCollector.getInstance().registerForMobileMessages(token);
        result.success(null);
        return;
      case "handleMobileMessage":
        Map<String, String> msgData = call.argument("data");
        result.success(SASCollector.getInstance().handleMobileMessage(msgData));
        return;
      case "isEnabled":
        result.success(SASCollector.getInstance().isInitialized());
        return;
      case "getSessionBindingParameter":
        String bindingParam = SASCollector.getInstance().getSessionBindingParameter();
        System.out.println("bindingParam: " + bindingParam);
        result.success(bindingParam);
        return;
      case "resetDeviceId":
        SASCollector.getInstance().resetDeviceID();
        result.success(null);
        return;
      case "getDeviceId":
        result.success(SASCollector.getInstance().getDeviceID());
        return;
      case "getCi360Id":
        result.success(SASCollector.getInstance().getCi360Id());
        return;
      case "setCi360Id":
        SASCollector.getInstance().setCi360Id(call.argument("ci360Id"));
        result.success(null);
        return;
      case "getTenantId":
        result.success(SASCollector.getInstance().getTenantID());
        return;
      case "getSessionId":
        result.success(SASCollector.getInstance().getSessionID());
        return;
      case "getLoadId":
        result.success(SASCollector.getInstance().getLoadID());
        return;
      case "setTenantId":
        String newId = call.argument("tenantId");
        runtimeTenantId = newId;
        SASCollector.getInstance().setTenantID(newId);
        result.success(null);
        return;
      case "getTagServer":
        result.success(SASCollector.getInstance().getTagServer());
        return;
      case "setTagServer":
        String newServer = call.argument("tagServer");
        runtimeTagServer = newServer;
        SASCollector.getInstance().setTagServer(newServer);
        result.success(null);
        return;
      case "disableLocationMonitoring":
        SASCollector.getInstance().disableLocationMonitoring();
        result.success(null);
        return;
      case "startMonitoringLocation":
        SASCollector.getInstance().startMonitoringLocation();
        result.success(null);
        return;
      case "shutdown":
        SASCollector.getInstance().shutdown();
        result.success(null);
        return;
      case "getApplicationVersion":
        result.success(SASCollector.getInstance().getApplicationVersion());
        return;
      case "setApplicationVersion":
        String newVersion = call.argument("appVersion");
        SASCollector.getInstance().setApplicationVersion(newVersion);
        result.success(null);
        return;
      case "getSDKVersion":
        result.success("");
        return;
      case "setTenant":
        String tenantId = call.argument("tenantId");
        String tagServer = call.argument("tagServer");
        String appId = call.argument("appId");
        runtimeTenantId = tenantId;
        runtimeTagServer = tagServer;
        runtimeAppId = appId;
        SASCollector.getInstance().setApplicationID(appId);
        SASCollector.getInstance().setTenantID(tenantId);
        SASCollector.getInstance().setTagServer(tagServer);
        SASCollector.getInstance().initialize(context);
        result.success(tenantId != null && tenantId.equals(SASCollector.getInstance().getTenantID()));
        return;
      case "loadSpotData":
        loadSpotData(call, result);
        return;
      case "loadSpotDataWithIds":
        loadSpotDataWithIds(call, result);
        return;
      case "registerSpotViewable":
        SASCollector.getInstance().registerSpotViewable(call.argument("spotId"));
        result.success(null);
        return;
      case "registerSpotClicked":
        SASCollector.getInstance().registerSpotClicked(call.argument("spotId"));
        result.success(null);
        return;
      case "registerSpotViewableWithIds":
        SASCollector.getInstance().registerSpotViewable(
          call.argument("spotId"),
          call.argument("taskId"),
          call.argument("creativeId"),
          call.argument("recGroup"),
          null
        );
        result.success(null);
        return;
      case "registerSpotClickedWithIds":
        SASCollector.getInstance().registerSpotClicked(
          call.argument("spotId"),
          call.argument("taskId"),
          call.argument("creativeId"),
          call.argument("recGroup"),
          null
        );
        result.success(null);
        return;
      case "registerSpotViewableWithRequestId":
        SASCollector.getInstance().registerSpotViewable(
          call.argument("spotKey"),
          call.argument("taskId"),
          call.argument("creativeId"),
          call.argument("recGroup"),
          call.argument("requestId")
        );
        result.success(null);
        return;
      case "registerSpotClickedWithRequestId":
        SASCollector.getInstance().registerSpotClicked(
          call.argument("spotKey"),
          call.argument("taskId"),
          call.argument("creativeId"),
          call.argument("recGroup"),
          call.argument("requestId")
        );
        result.success(null);
        return;
      default:
        result.notImplemented();
        return;
    }

  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
    channel.setMethodCallHandler(null);
  }

  @Override
  public void onDetachedFromActivity() {
    canonicalAdapter.setActivity(null);
  }

  @Override
  public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
    canonicalAdapter.setActivity(binding.getActivity());
  }

  @Override
  public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
    System.out.println("onAttachedToActivity is called");
    canonicalAdapter.setActivity(binding.getActivity());
    applyRuntimeConfiguration();
  }

  @Override
  public void onDetachedFromActivityForConfigChanges() {
    canonicalAdapter.setActivity(null);
  }


  private void loadSpotData(@NonNull MethodCall call, @NonNull Result result) {
    String spotId = call.argument("spotId");
    Map<String, String> attrs = call.argument("attrs");
    SASCollector.SpotDataCallback callback = new SASCollector.SpotDataCallback() {
      @Override
      public void data(String spotId, String content) {
        new Handler(Looper.getMainLooper()).post(() -> result.success(content));
      }

      @Override
      public void noData(String spotId) {
        new Handler(Looper.getMainLooper()).post(() -> result.success("No Data"));
      }

      @Override
      public void failure(String spotId, int errCode, String errMsg) {
        new Handler(Looper.getMainLooper()).post(
          () -> result.error("loadSpotData", errMsg, errCode)
        );
      }
    };
    if (attrs == null || attrs.isEmpty()) {
      SASCollector.getInstance().loadSpotData(spotId, callback);
    } else {
      SASCollector.getInstance().loadSpotData(spotId, attrs, callback);
    }
  }

  private void loadSpotDataWithIds(@NonNull MethodCall call, @NonNull Result result) {
    String spotId = call.argument("spotId");
    Map<String, String> attrs = call.argument("attrs");
    SASCollector.SpotDataCallback callback = new SASCollector.SpotDataCallback() {
      @Override
      public void data(String spotId, String content) {
        HashMap<String, Object> response = new HashMap<>();
        response.put("spotId", spotId);
        response.put("content", content);
        new Handler(Looper.getMainLooper()).post(() -> result.success(response));
      }

      @Override
      public void noData(String spotId) {
        HashMap<String, Object> response = new HashMap<>();
        response.put("spotId", spotId);
        response.put("content", "No Data");
        new Handler(Looper.getMainLooper()).post(() -> result.success(response));
      }

      @Override
      public void failure(String spotId, int errCode, String errMsg) {
        new Handler(Looper.getMainLooper()).post(
          () -> result.error("loadSpotDataWithIds", errMsg, errCode)
        );
      }
    };
    if (attrs == null || attrs.isEmpty()) {
      SASCollector.getInstance().loadSpotData(spotId, callback);
    } else {
      SASCollector.getInstance().loadSpotData(spotId, attrs, callback);
    }
  }

  private void applyRuntimeConfiguration() {
    if (!TextUtils.isEmpty(runtimeAppId)) {
      SASCollector.getInstance().setApplicationID(runtimeAppId);
    }
    if (!TextUtils.isEmpty(runtimeTenantId)) {
      SASCollector.getInstance().setTenantID(runtimeTenantId);
    }
    if (!TextUtils.isEmpty(runtimeTagServer)) {
      SASCollector.getInstance().setTagServer(runtimeTagServer);
    }
  }

  private static final class FlutterRuntimeHost
    implements SASCollectorCI360AndroidAdapter.RuntimeHost {
    private final MethodChannel channel;

    private FlutterRuntimeHost(MethodChannel channel) {
      this.channel = channel;
    }

    @Override public void manageTenant(
      Map<String, Object> inputs,
      CI360AndroidExecutor.Callback callback
    ) {
      request("STORAGE_TENANT_MANAGE", inputs, callback);
    }

    @Override public void manageSpotDefinitions(
      Map<String, Object> inputs,
      CI360AndroidExecutor.Callback callback
    ) {
      request("STORAGE_SPOT_DEFINITIONS_MANAGE", inputs, callback);
    }

    @Override public void manageDebugLog(
      Map<String, Object> inputs,
      CI360AndroidExecutor.Callback callback
    ) {
      request("STORAGE_DEBUG_LOG_MANAGE", inputs, callback);
    }

    @Override public void manageNotifications(
      Map<String, Object> inputs,
      CI360AndroidExecutor.Callback callback
    ) {
      request("STORAGE_NOTIFICATIONS_MANAGE", inputs, callback);
    }

    @Override public void presentContent(
      Map<String, Object> inputs,
      CI360AndroidExecutor.Callback callback
    ) {
      request("PRESENT_CONTENT", inputs, callback);
    }

    @Override public void writeDisabledState(
      boolean disabled,
      CI360AndroidExecutor.Callback callback
    ) {
      Map<String, Object> inputs = new HashMap<>();
      inputs.put("disabled", disabled);
      request("SDK_DISABLED_STATE_WRITE", inputs, callback);
    }

    @Override public void readActiveConfiguration(
      CI360AndroidExecutor.Callback callback
    ) {
      request("ACTIVE_CONFIGURATION_READ", Collections.emptyMap(), callback);
    }

    private void request(
      String effect,
      Map<String, Object> inputs,
      CI360AndroidExecutor.Callback callback
    ) {
      Map<String, Object> request = new HashMap<>();
      request.put("effect", effect);
      request.put("inputs", inputs);
      channel.invokeMethod("CI360RuntimeHostRequest", request, new Result() {
        @Override public void success(Object value) {
          callback.onSuccess(CI360AndroidExecutor.Result.completed(
            value instanceof Map
              ? (Map<String, Object>) value
              : Collections.emptyMap()
          ));
        }
        @Override public void error(String code, String message, Object details) {
          callback.onFailure(new CI360AndroidExecutor.Failure(code, message, null));
        }
        @Override public void notImplemented() {
          callback.onFailure(new CI360AndroidExecutor.Failure(
            "runtime_host_missing",
            "Flutter runtime host did not handle " + effect + ".",
            null
          ));
        }
      });
    }
  }
}
