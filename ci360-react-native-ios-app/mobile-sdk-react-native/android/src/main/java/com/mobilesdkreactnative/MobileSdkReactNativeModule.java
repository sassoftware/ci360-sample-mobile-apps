//
//#*************************************************************************************************************#
//# Application Name: SAS CI360 React Native Demo Application                                                        #
//# File Name: MobileSdkReactNativeModule.java                                                                                   #
//# File Description: Implements the React Native bridge module exposing CI360 SDK initialization, identity, push, and event APIs. #
//# Author: SAS Global CX-CI                                                                                    #
//# Date: 31-October-2023
//# Copyright  2026, SAS Institute Inc., Cary, NC, USA.  All Rights Reserved.                                   #
//# SPDX-License-Identifier: Apache-2.0                                                                         #
//#*************************************************************************************************************#
//
package com.mobilesdkreactnative;

import android.app.Activity;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.graphics.Color;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.text.TextUtils;
import android.util.Log;
import androidx.annotation.NonNull;
import androidx.annotation.RequiresApi;

import com.facebook.react.bridge.Arguments;
import com.facebook.react.bridge.Callback;
import com.facebook.react.bridge.Promise;
import com.facebook.react.bridge.ReactApplicationContext;
import com.facebook.react.bridge.ReactContextBaseJavaModule;
import com.facebook.react.bridge.ReactMethod;
import com.facebook.react.bridge.ReadableMap;
import com.facebook.react.bridge.WritableMap;
import com.facebook.react.module.annotations.ReactModule;
import com.google.firebase.messaging.FirebaseMessaging;
import com.sas.mkt.mobile.sdk.SASCollector;
import com.sas.mkt.mobile.sdk.util.SLog;


import java.util.HashMap;
import java.util.Map;

@ReactModule(name = MobileSdkReactNativeModule.NAME)
public class MobileSdkReactNativeModule extends ReactContextBaseJavaModule {
    public static final String NAME = "MobileSdkReactNative";
    private String runtimeTenantId;
    private String runtimeTagServer;
    private String runtimeAppId;
    private String runtimeApplicationVersion;

    public MobileSdkReactNativeModule(ReactApplicationContext reactContext) {
        super(reactContext);
        // Off by default; without this the SDK's own setTagServer/MidtierServices/host-resolution
        // lines never reach logcat, which is the only way to verify a tenant switch actually
        // redirected traffic (getters alone aren't proof -- they update even when it didn't).
        SLog.setLevel(SLog.DEBUG);
    }

  @Override
    @NonNull
    public String getName() {
        return NAME;
    }

    @ReactMethod
    public void setAppVersionAndInitSDK(String appVersion) {
      if (appVersion.matches("^\\d+\\.\\d+\\.\\d+$")) {
        runtimeApplicationVersion = appVersion;
        SASCollector.getInstance().setApplicationVersion(appVersion);
      } else {
        runtimeApplicationVersion = "0.0.1";
        SASCollector.getInstance().setApplicationVersion("0.0.1");
      }
      SASCollector.getInstance().initialize(getCurrentActivity());
      applyRuntimeConfiguration();
      try {
        FirebaseMessaging.getInstance().getToken().addOnSuccessListener(token -> {
          Log.d("SASModule", "token="+token);
          if(!TextUtils.isEmpty(token)) {
            SASCollector.getInstance().registerForMobileMessages(token);
          }
        });
      } catch (IllegalStateException exception) {
        // This build has no google-services.json / Google Services plugin, so FirebaseApp
        // is never auto-initialized -- push-token registration is optional for the SDK
        // init this method performs; failing it shouldn't crash the whole init.
        Log.w("SASModule", "Firebase is not configured; skipping push token registration", exception);
      }
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        setPushChannel();
      }
    }

    @ReactMethod
    public void shutdown() {
      // Required before re-initializing with a different tenant: initialize() is a no-op once
      // isInitialized() is already true, so a bare re-init after new setters never rebuilds the
      // SDK's networking layer against the new tag server -- only shutdown() clears that guard.
      SASCollector.getInstance().shutdown();
    }

    @ReactMethod
    public void newPage(String uri) {
      SASCollector.getInstance().newPage(uri);
    }

    @ReactMethod
    public void addAppEvent(String eventKey, ReadableMap data) {
      if (data == null) {
        SASCollector.getInstance().addAppEvent(eventKey, null);
        return;
      }
      HashMap<String, Object> rawData = data.toHashMap();
      HashMap<String, String> convertedData = new HashMap<>();
      for (Map.Entry<String, Object> entry : rawData.entrySet()) {
        if(entry.getValue() instanceof String) {
          convertedData.put(entry.getKey(), (String)entry.getValue());
        }
      }
      SASCollector.getInstance().addAppEvent(eventKey, convertedData);
    }

   @ReactMethod
   public void identity(String value, String type, Promise promise) {
     SASCollector.getInstance().identity(value, type, new SASCollector.IdentityCallbackWithMessage() {
       @Override
       public void onComplete(boolean b, String message) {
         SLog.d("Identity", "Identity called with: " + (b ? "success" : "failure"));
         SLog.d("Identity callback message", message);

         new Handler(Looper.getMainLooper()).post(new Runnable() {
           @Override
           public void run() {
             promise.resolve(b);
           }
         });
       }
     });
   }

    @ReactMethod
    public void detachIdentity(Promise promise) { //SASCollector.DetachIdentityCallback callback
      SASCollector.getInstance().detachIdentity(new SASCollector.DetachIdentityCallback() {
        @Override
        public void onComplete(boolean b) {
          new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
               promise.resolve(b);
            }
          });
        }
      });
    }

    @ReactMethod
    public void startMonitoringLocation() {
      SASCollector.getInstance().startMonitoringLocation();
    }

    @ReactMethod
    public void disableLocationMonitoring() {
      SASCollector.getInstance().disableLocationMonitoring();
    }

    @ReactMethod
    public void resetDeviceID() {
      SASCollector.getInstance().resetDeviceID();
    }

    @ReactMethod
    public void getDeviceID(Callback callback) {
      callback.invoke(readSdkValue(() -> SASCollector.getInstance().getDeviceID()));
    }

    @ReactMethod
    public void getCi360Id(Callback callback) {
      callback.invoke(readSdkValue(() -> SASCollector.getInstance().getCi360Id()));
    }

    @ReactMethod
    public void setCi360Id(String ci360Id) {
      SASCollector.getInstance().setCi360Id(ci360Id);
    }

    @ReactMethod
    public void getTenantID(Callback callback) {
      callback.invoke(runtimeTenantId != null
        ? runtimeTenantId
        : readSdkValue(() -> SASCollector.getInstance().getTenantID()));
    }

    @ReactMethod
    public void getSessionID(Callback callback) {
      callback.invoke(readSdkValue(() -> SASCollector.getInstance().getSessionID()));
    }

    @ReactMethod
    public void getLoadID(Callback callback) {
      callback.invoke(readSdkValue(() -> SASCollector.getInstance().getLoadID()));
    }

    @ReactMethod
    public void getApplicationVersion(Callback callback) {
      if (runtimeApplicationVersion != null) {
        callback.invoke(runtimeApplicationVersion);
        return;
      }
      try {
        callback.invoke(getReactApplicationContext()
          .getPackageManager()
          .getPackageInfo(getReactApplicationContext().getPackageName(), 0)
          .versionName);
      } catch (Exception exception) {
        callback.invoke("");
      }
    }

  @ReactMethod
  public void setTenantId(String tenantId) {
    runtimeTenantId = tenantId;
    SASCollector.getInstance().setTenantID(tenantId);
  }

  @ReactMethod
  public void setTagServer(String tagServer) {
    runtimeTagServer = tagServer;
    SASCollector.getInstance().setTagServer(tagServer);
  }

  @ReactMethod
  public void setAppId(String appId) {
    runtimeAppId = appId;
    SASCollector.getInstance().setApplicationID(appId);
  }

  @ReactMethod
  public void setApplicationVersion(String version) {
      if (version.matches("^\\d+\\.\\d+\\.\\d+$")) {
        runtimeApplicationVersion = version;
        SASCollector.getInstance().setApplicationVersion(version);
      }
  }

    @ReactMethod
    public void getTagServer(Callback callback) {
      callback.invoke(runtimeTagServer != null
        ? runtimeTagServer
        : readSdkValue(() -> SASCollector.getInstance().getTagServer()));
    }

    private interface SdkStringReader {
      String read();
    }

    private String readSdkValue(SdkStringReader reader) {
      try {
        String value = reader.read();
        return value == null ? "" : value;
      } catch (RuntimeException exception) {
        Log.d("SASModule", "SDK diagnostic value is unavailable before initialization");
        return "";
      }
    }

    @ReactMethod
    public void registerForMobileMessage(String token) {
      SASCollector.getInstance().registerForMobileMessages(token);
    }

  @ReactMethod
  public void handleMobileMessage(ReadableMap data, Callback callback) {
      HashMap<String, String> convertedData = MapConverter.convertReadableMapToHashMap(data);
    SASCollector.getInstance().handleMobileMessage(convertedData);
    callback.invoke(true);
  }

  @ReactMethod
  public void loadSpotData(String spotId, ReadableMap attributes, Promise promise) {
      SASCollector.SpotDataCallback spotDataCallback = new SASCollector.SpotDataCallback() {
        @Override
        public void data(String spotId, String content) {
          new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
              promise.resolve(content);
            }
          });
        }
        @Override
        public void noData(String spotData) {
          new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
               promise.resolve("");
            }
          });
        }
        @Override
        public void failure(String spotId, int errCode, String errMsg) {
          new Handler(Looper.getMainLooper()).post(new Runnable() {
            @Override
            public void run() {
               promise.reject("loadSpotData", errMsg);
            }
          });
        }
      };
      if (attributes == null) {
        SASCollector.getInstance().loadSpotData(spotId, spotDataCallback);
      } else {
        HashMap<String, String> convertedAttrs = MapConverter.convertReadableMapToHashMap(attributes);
        SASCollector.getInstance().loadSpotData(spotId, convertedAttrs, spotDataCallback);
      }
  }

  @ReactMethod
  public void loadSpotDataWithIds(String spotId, ReadableMap attributes, Promise promise) {
      SASCollector.SpotDataCallback spotDataCallback = new SASCollector.SpotDataCallback() {
        @Override
        public void data(String returnedSpotId, String content) {
          WritableMap response = buildSpotDataResponse(returnedSpotId, content);
          new Handler(Looper.getMainLooper()).post(() -> promise.resolve(response));
        }

        @Override
        public void noData(String returnedSpotId) {
          WritableMap response = buildSpotDataResponse(returnedSpotId, "");
          new Handler(Looper.getMainLooper()).post(() -> promise.resolve(response));
        }

        @Override
        public void failure(String returnedSpotId, int errCode, String errMsg) {
          new Handler(Looper.getMainLooper()).post(
            () -> promise.reject("loadSpotDataWithIds", errMsg)
          );
        }
      };
      if (attributes == null) {
        SASCollector.getInstance().loadSpotData(spotId, spotDataCallback);
      } else {
        HashMap<String, String> convertedAttrs = MapConverter.convertReadableMapToHashMap(attributes);
        SASCollector.getInstance().loadSpotData(spotId, convertedAttrs, spotDataCallback);
      }
  }

  private WritableMap buildSpotDataResponse(String spotId, String content) {
      WritableMap response = Arguments.createMap();
      response.putString("spotId", spotId);
      response.putString("content", content);
      response.putString("taskId", "");
      response.putString("creativeId", "");
      response.putString("recGroup", "");
      response.putString("requestId", "");
      return response;
  }

  @ReactMethod
  public void registerSpotViewable(String spotId) {
      SASCollector.getInstance().registerSpotViewable(spotId);
  }
  @ReactMethod
  public void registerSpotClicked(String spotId) {
      SASCollector.getInstance().registerSpotClicked(spotId);
  }

  @ReactMethod
  public void registerSpotViewableWithIds(
    String spotId,
    String taskId,
    String creativeId,
    String recGroup,
    String requestId
  ) {
      SASCollector.getInstance().registerSpotViewable(spotId, taskId, creativeId, recGroup, requestId);
  }

  @ReactMethod
  public void registerSpotClickedWithIds(
    String spotId,
    String taskId,
    String creativeId,
    String recGroup,
    String requestId
  ) {
      SASCollector.getInstance().registerSpotClicked(spotId, taskId, creativeId, recGroup, requestId);
  }

  @RequiresApi(api = Build.VERSION_CODES.O)
  private void setPushChannel() {
    NotificationManager notificationManager =
      (NotificationManager) getCurrentActivity().getSystemService(getCurrentActivity().NOTIFICATION_SERVICE);

    String customAndroidChannel = "ReactNativePushChannel";
    CharSequence channelName = "React Native Channel";
    int importance = NotificationManager.IMPORTANCE_HIGH;
    NotificationChannel notificationChannel = new NotificationChannel(customAndroidChannel, channelName, importance);
    notificationChannel.enableLights(true);
    notificationChannel.setLightColor(Color.RED);
    notificationChannel.enableVibration(true);
    notificationChannel.setShowBadge(true);
    notificationChannel.setVibrationPattern(new long[]{100, 200, 300, 400, 500, 400, 300, 200, 400});
    notificationManager.createNotificationChannel(notificationChannel);

    SASCollector.getInstance().setPushNotificationChannelId(customAndroidChannel);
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
}
