# CI 360 Mobile SDK API Cookbook

<a id="back-to-top"></a>

## Working with the React Native Android and CI360 Mobile SDK

This cookbook is a side-by-side reference for adding CI 360 Mobile SDK capabilities to your own
app, comparing the **Native Android SDK (Kotlin)** integration in `ci360-android-app` against the
**React Native (TypeScript)** integration in this app. Each example shows the native SDK call next
to the equivalent React Native path: the native-module bridge (Java, in the vendored
`mobile-sdk-react-native` package) that exposes the SDK method to JavaScript, followed by the
TypeScript wrapper and the screen that actually calls it. Every snippet below is copied or adapted
directly from the source in this monorepo — nothing here is a hypothetical API.

Where the two apps' feature sets don't line up exactly (for example, the native app's Content,
Search, and Server-Side Content screens have no React Native counterpart yet), the mismatch is
called out inline rather than papered over.

## Table of Contents

- [Framework Versions](#framework-versions)
- [Functionality Comparisons](#functionality-comparisons)
  - [Example: Initialize SDK](#example-initialize-sdk)
  - [Example: Reset Device ID](#example-reset-device-id)
  - [Example: New Session](#example-new-session)
  - [Example: Detach Identity](#example-detach-identity)
  - [Example: Disable SDK](#example-disable-sdk)
  - [Example: Identify Visitor](#example-identify-visitor)
  - [Example: Custom Event](#example-custom-event)
  - [Example: Page Tracking](#example-page-tracking)
  - [Example: Product View and Cart Event](#example-product-view-and-cart-event)
  - [Example: Device Token Registration](#example-device-token-registration)
  - [Example: Location and Geofence Monitoring](#example-location-and-geofence-monitoring)
  - [Example: Spot Data Load and Register](#example-spot-data-load-and-register)
  - [Example: Diagnostics SDK Values](#example-diagnostics-sdk-values)

## Framework Versions

**Native Android (Kotlin)** — `ci360-android-app`

- Android Gradle Plugin: `8.6.1`
- Kotlin: `2.0.21`
- compileSdk / targetSdk: `35` · minSdk: `24`
- JDK: `17`
- CI 360 Mobile SDK (`libs/SASCollector.jar`): `1.90.1`
- Key libraries: `androidx.core:core-ktx:1.15.0`, `androidx.appcompat:appcompat:1.7.0`,
  `com.google.android.material:material:1.12.0`

**React Native (TypeScript)** — `ci360-react-native-android-app`

- React Native: `0.76.5`
- React: `18.3.1`
- TypeScript: `5.0.4`
- Node.js: `>= 18`
- CI 360 Mobile SDK bridge package: `mobile-sdk-react-native@0.1.0` (vendors the same
  `SASCollector.jar` `1.90.1` for Android as the native app)
- Android platform config (`android/build.gradle`): compileSdk `35` · minSdk `24` ·
  targetSdk `34` · buildToolsVersion `35.0.0` · Kotlin plugin `1.9.24` · NDK `26.1.10909125`
- Key libraries: `@react-navigation/native@7.3.8`, `@react-navigation/bottom-tabs@7.18.8`,
  `@react-navigation/native-stack@7.17.10`, `react-native-screens@4.7.0`,
  `react-native-safe-area-context@5.2.0`, `@react-native-async-storage/async-storage@^2.1.2`

## Functionality Comparisons

### Example: Initialize SDK

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
private fun applyTenantConfig(config: TenantConfig) {
    val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
    if (collector.isInitialized()) collector.shutdown()
    if (config.tenantId.isNotBlank()) collector.setTenantID(config.tenantId)
    if (config.appId.isNotBlank()) collector.setApplicationID(config.appId)
    if (config.tagServer.isNotBlank()) collector.setTagServer(mobileTagServer(config.tagServer))
    collector.initialize(applicationContext)
}

// Home screen "Initialize CI 360" row
onClick = {
    val config = tenantStore.current()
    if (config == null) {
        toast("Save a tenant config first")
    } else {
        applyTenantConfig(config)
        toast("Initialize called")
    }
}
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge exposes the setters and the init call:

```java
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
  ...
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
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts` wraps the bridge calls in one `initialize()`:

```ts
async initialize(tenantId: string, appId: string, tagServer: string): Promise<boolean> {
  // initialize() is a no-op once the SDK is already initialized, so setters made after that
  // point never rebuild its networking layer -- shutdown first so a switch actually takes.
  if (initialized) Ci360.shutdown();
  Ci360.setTenantId(tenantId);
  Ci360.setTagServer(mobileTagServer(tagServer));
  Ci360.setAppId(appId);
  Ci360.setAppVersionAndInitSDK(APP_VERSION);
  initialized = true;
  logEvent('success', 'CI 360', `Initialize called: tenant=${tenantId} appId=${appId} tagServer=${tagServer}`);
  return true;
},
```

3. `src/screens/HomeScreen.tsx` calls it from the "Initialize CI 360" row:

```ts
{
  id: 'initialize',
  title: 'Initialize CI 360',
  subtitle: 'Initialize CI 360 mobile SDK',
  onPress: () =>
    withSavedConfig(async (tenantId, appId, tagServer) => {
      await CI360SDK.initialize(tenantId, appId, tagServer);
      showToast('Initialize called');
    }),
},
```

</details>

[Back to Top](#back-to-top)

---

### Example: Reset Device ID

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
com.sas.mkt.mobile.sdk.SASCollector.getInstance().resetDeviceID()
toast("Device ID reset")
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge:

```java
@ReactMethod
public void resetDeviceID() {
  SASCollector.getInstance().resetDeviceID();
}
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts`:

```ts
resetDeviceId(): void {
  Ci360.resetDeviceId();
  logEvent('success', 'CI 360', 'Device ID reset');
},
```

3. `src/screens/HomeScreen.tsx`:

```ts
{
  id: 'resetDeviceId',
  title: 'Reset Device ID',
  subtitle: 'Reset the CI 360 device ID',
  onPress: async () => {
    CI360SDK.resetDeviceId();
    showToast('Device ID reset');
  },
},
```

</details>

[Back to Top](#back-to-top)

---

### Example: New Session

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
// Reapply the saved config, not just shutdown()+initialize() alone --
// a bare restart falls back to whatever's in assets/SASCollector.properties.
if ("newSession" in enabled) {
    onClick = {
        val config = tenantStore.current()
        if (config == null) {
            toast("Save a tenant config first")
        } else {
            applyTenantConfig(config)
            toast("New session started")
        }
    }
}
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. `src/sdk.ts` shuts the SDK down and re-initializes it against the same saved config:

```ts
async newSession(tenantId: string, appId: string, tagServer: string): Promise<boolean> {
  if (initialized) Ci360.shutdown();
  initialized = false;
  return this.initialize(tenantId, appId, tagServer);
},
```

2. `src/screens/HomeScreen.tsx`:

```ts
{
  id: 'newSession',
  title: 'New Session',
  subtitle: 'Restart SDK collection without changing identity',
  onPress: () =>
    withSavedConfig(async (tenantId, appId, tagServer) => {
      await CI360SDK.newSession(tenantId, appId, tagServer);
      showToast('New session started');
    }),
},
```

</details>

[Back to Top](#back-to-top)

---

### Example: Detach Identity

<details><summary>Click to expand</summary>

Both apps expose two entry points that share one code path: **Detach Identity** and
**Detach & Re-Initialize** (detach, then initialize again).

**Using the Native Android SDK (Kotlin):**

```kotlin
private fun detachIdentityScreen(reinitialize: Boolean): View {
    ...
    Style.primaryButton(this, title) {
        val callback = com.sas.mkt.mobile.sdk.SASCollector.DetachIdentityCallback { success ->
            runOnUiThread {
                val message = "$title ${if (success) "succeeded" else "failed"}"
                toast(message)
            }
        }
        val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
        if (reinitialize) collector.shutdownAndDetachIdentity(callback) else collector.detachIdentity(callback)
    }
}
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`. Note the
native SDK exposes a dedicated `shutdownAndDetachIdentity()` for the re-initialize variant.

**Using React Native with TypeScript:**

1. Native module bridge — the vendored bridge only exposes plain `detachIdentity()` (no
   `shutdownAndDetachIdentity` counterpart), resolved as a `Promise<boolean>`:

```java
@ReactMethod
public void detachIdentity(Promise promise) {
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
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts` recreates the re-initialize behavior in JavaScript by calling `initialize()`
   again after a successful detach:

```ts
async detachIdentity(options: {
  reinitialize?: boolean;
  tenantId?: string;
  appId?: string;
  tagServer?: string;
} = {}): Promise<boolean> {
  const ok = await Ci360.detachIdentity();
  logEvent(ok ? 'success' : 'error', 'CI 360', `detachIdentity() -> ${ok}`);
  if (options.reinitialize && ok) {
    await this.initialize(options.tenantId ?? '', options.appId ?? '', options.tagServer ?? '');
  }
  return ok;
},
```

3. `src/screens/IdentityScreens.tsx` powers both `DetachIdentityScreen` and
   `DetachReinitializeScreen` from one shared component:

```ts
const onPress = async () => {
  const config = await loadTenantConfig();
  const ok = await CI360SDK.detachIdentity({
    reinitialize,
    tenantId: config.tenantId,
    appId: config.appId,
    tagServer: config.tagServer,
  });
  const message = `${title} ${ok ? 'succeeded' : 'failed'}`;
  showToast(message);
};
```

</details>

[Back to Top](#back-to-top)

---

### Example: Disable SDK

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
if ("disableSdk" in enabled) {
    onClick = {
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().shutdown()
        toast("SDK shutdown called")
    }
}
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge:

```java
@ReactMethod
public void shutdown() {
  // Required before re-initializing with a different tenant: initialize() is a no-op once
  // isInitialized() is already true, so a bare re-init after new setters never rebuilds the
  // SDK's networking layer against the new tag server -- only shutdown() clears that guard.
  SASCollector.getInstance().shutdown();
}
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts`:

```ts
shutdown(): void {
  if (initialized) Ci360.shutdown();
  initialized = false;
  logEvent('success', 'CI 360', 'SDK shut down');
},
```

3. `src/screens/SettingsScreen.tsx`:

```ts
if (enabled.has('disableSdk')) {
  sdkControlRows.push({
    id: 'disableSdk',
    title: 'Disable SDK',
    subtitle: 'Turn CI 360 collection off',
    iconId: 'disable',
    onPress: () => {
      CI360SDK.shutdown();
      showToast('SDK shut down');
    },
  });
}
```

</details>

[Back to Top](#back-to-top)

---

### Example: Identify Visitor

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
com.sas.mkt.mobile.sdk.SASCollector.getInstance().identity(type, value) { success, message ->
    runOnUiThread {
        val logMessage = "Identity ${if (success) "succeeded" else "failed"}: $type${message?.let { " ($it)" } ?: ""}"
        toast(logMessage)
    }
}
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge — note the argument order is `(value, type)`, the reverse of the native
   SDK's `identity(type, value)`:

```java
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
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts` restores the `(type, value)` order for the app-facing API:

```ts
async identify(type: string, value: string): Promise<boolean> {
  const ok = await Ci360.identity(value, type);
  logEvent(ok ? 'success' : 'error', 'Profile', `identity(${type}=${value}) -> ${ok}`);
  return ok;
},
```

3. `src/screens/ProfileScreen.tsx`:

```ts
const onIdentify = async () => {
  const t = type.trim();
  const v = value.trim();
  if (!t || !v) {
    showToast('Identity type and value are required');
    return;
  }
  const success = await CI360SDK.identify(t, v);
  showToast(`Identity ${success ? 'succeeded' : 'failed'}: ${t}`);
};
```

</details>

[Back to Top](#back-to-top)

---

### Example: Custom Event

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(name, attributes)
toast("Sent event: $name")
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge — only `String`-valued attributes survive the conversion from the JS
   object:

```java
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
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts`:

```ts
addAppEvent(eventKey: string, data: Record<string, unknown> | null): void {
  Ci360.addAppEvent(eventKey, data);
  logEvent('info', 'Events', `addAppEvent(${eventKey})`);
},
```

3. `src/screens/EventsScreens.tsx` (`CustomEventScreen`):

```ts
const onSend = () => {
  const trimmed = name.trim();
  if (!trimmed) {
    showToast('Event name required');
    return;
  }
  const parsed = jsonToStringMap(attributes);
  if (parsed === null) {
    showToast('Invalid attributes JSON');
    return;
  }
  CI360SDK.addAppEvent(trimmed, parsed);
  showToast(`Sent event: ${trimmed}`);
};
```

</details>

[Back to Top](#back-to-top)

---

### Example: Page Tracking

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
com.sas.mkt.mobile.sdk.SASCollector.getInstance().newPage(uri)
toast("Tracked page: $uri")
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge:

```java
@ReactMethod
public void newPage(String uri) {
  SASCollector.getInstance().newPage(uri);
}
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts`:

```ts
newPage(uri: string): void {
  Ci360.newPage(uri);
  logEvent('info', 'Events', `newPage(${uri})`);
},
```

3. `src/screens/EventsScreens.tsx` (`NewPageEventScreen`):

```ts
const onSend = () => {
  const trimmed = uri.trim() || '/';
  CI360SDK.newPage(trimmed);
  showToast(`Tracked page: ${trimmed}`);
};
```

</details>

[Back to Top](#back-to-top)

---

### Example: Product View and Cart Event

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
// Product View -- plain addAppEvent()
com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(name, attributes)

// Cart Event -- SASCollectorEvent + addCartItem()
val event = com.sas.mkt.mobile.sdk.SASCollectorEvent(name, LinkedHashMap())
event.addCartItem(cartItem)
com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(event)
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`. The native
SDK exposes a dedicated `SASCollectorEvent.addCartItem()` for cart events.

**Using React Native with TypeScript:**

`src/screens/EventsScreens.tsx` (`ProductViewCartEventScreen`) sends the product view exactly like
a custom event, and discloses that the cart event falls back to the same generic `addAppEvent`
path because the vendored bridge has no cart-specific API:

```ts
const onSendProductView = () => {
  const trimmed = productViewName.trim();
  if (!trimmed) {
    showToast('Event name required');
    return;
  }
  const parsed = jsonToStringMap(productAttributes);
  if (parsed === null) {
    showToast('Invalid attributes JSON');
    return;
  }
  CI360SDK.addAppEvent(trimmed, parsed);
  showToast(`Sent product view event: ${trimmed}`);
};

const onSendCartEvent = () => {
  const trimmed = cartEventName.trim();
  ...
  // NOTE: the vendored native bridge doesn't expose a dedicated cart-event API (Flutter's
  // addCartEvent), only the generic addAppEvent -- disclosed, not silently substituted.
  CI360SDK.addAppEvent(trimmed, parsed);
  showToast(`Sent cart event: ${trimmed}`);
};
```

Both calls go through the same `addAppEvent` bridge method and `src/sdk.ts` wrapper shown in
[Example: Custom Event](#example-custom-event).

</details>

[Back to Top](#back-to-top)

---

### Example: Device Token Registration

<details><summary>Click to expand</summary>

The native app's Notifications screen also maintains a full push/in-app message inbox via
`SASMobileMessagingDelegate2`; that inbox has no React Native port yet, so this example is scoped
to the capability both apps share: registering a device token with CI 360.

**Using the Native Android SDK (Kotlin):**

```kotlin
com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerForMobileMessages(token) { success ->
    runOnUiThread {
        toast(if (success) "Token registered" else "Token registration failed")
    }
}
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge:

```java
@ReactMethod
public void registerForMobileMessage(String token) {
  SASCollector.getInstance().registerForMobileMessages(token);
}
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `mobile-sdk-react-native/src/index.tsx` exports it directly (this call bypasses the app's
   `src/sdk.ts` wrapper):

```ts
export function registerForMobileMessage(token: string): void {
  NativeMobileSdkReactNative.registerForMobileMessage(token);
}
```

3. `src/screens/NotificationsScreen.tsx` imports the bridge package directly:

```ts
import * as Ci360 from 'mobile-sdk-react-native';

const onRegister = () => {
  const trimmed = token.trim();
  if (!trimmed) {
    showToast('Device token required');
    return;
  }
  Ci360.registerForMobileMessage(trimmed);
  logEvent('success', 'Notifications', `registerForMobileMessage(${trimmed})`);
  showToast('Token registered');
};
```

</details>

[Back to Top](#back-to-top)

---

### Example: Location and Geofence Monitoring

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
com.sas.mkt.mobile.sdk.SASCollector.getInstance().startMonitoringLocation()
toast("Requested location monitoring")

com.sas.mkt.mobile.sdk.SASCollector.getInstance().disableLocationMonitoring()
toast("Stopped location monitoring")
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`. The native
app also gates the "Start monitoring" action on a runtime location-permission check before making
this call.

**Using React Native with TypeScript:**

1. Native module bridge:

```java
@ReactMethod
public void startMonitoringLocation() {
  SASCollector.getInstance().startMonitoringLocation();
}

@ReactMethod
public void disableLocationMonitoring() {
  SASCollector.getInstance().disableLocationMonitoring();
}
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts`:

```ts
startMonitoringLocation(): void {
  Ci360.startMonitoringLocation();
  logEvent('info', 'Location', 'Started location monitoring');
},

disableLocationMonitoring(): void {
  Ci360.disableLocationMonitoring();
  logEvent('info', 'Location', 'Disabled location monitoring');
},
```

3. `src/screens/LocationScreen.tsx` — a disclosed simplification: this screen doesn't gate on a
   runtime permission check yet (`react-native-permissions` isn't installed), so the SDK calls
   fire unconditionally:

```ts
<PrimaryButton
  label="Start monitoring"
  onPress={() => {
    CI360SDK.startMonitoringLocation();
    showToast('Requested location monitoring');
  }}
/>
<DangerButton
  label="Stop monitoring"
  onPress={() => {
    CI360SDK.disableLocationMonitoring();
    showToast('Stopped location monitoring');
  }}
/>
```

</details>

[Back to Top](#back-to-top)

---

### Example: Spot Data Load and Register

<details><summary>Click to expand</summary>

The native app spreads this API across dedicated Content and Search screens (each bound to a
persisted Spot ID from Spot Definitions); the React Native app hasn't ported those screens yet, so
its Spot Definitions screen is a single free-form probe against one ad-hoc Spot ID. Both sides call
the same three SDK methods.

**Using the Native Android SDK (Kotlin):**

```kotlin
// Content screen's data-only spot
Style.primaryButton(this, "Load Data") {
    loadSpot(spotSettings.contentDataOnly, "Content") { data ->
        response.text = data
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.contentDataOnly)
    }
},
Style.dangerButton(this, "Register Click") {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.contentDataOnly)
    toast("Click registered")
},

// Shared loader used by Content and Search alike
private fun loadSpot(spotId: String, source: String, render: (String) -> Unit) {
    ...
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().loadSpotData(spotId, callback)
}
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge:

```java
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
      // ... noData() / failure() resolve/reject the same promise
    };
    if (attributes == null) {
      SASCollector.getInstance().loadSpotData(spotId, spotDataCallback);
    } else {
      HashMap<String, String> convertedAttrs = MapConverter.convertReadableMapToHashMap(attributes);
      SASCollector.getInstance().loadSpotData(spotId, convertedAttrs, spotDataCallback);
    }
}

@ReactMethod
public void registerSpotViewable(String spotId) {
    SASCollector.getInstance().registerSpotViewable(spotId);
}

@ReactMethod
public void registerSpotClicked(String spotId) {
    SASCollector.getInstance().registerSpotClicked(spotId);
}
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts`:

```ts
registerSpotViewable(spotId: string): void {
  Ci360.registerSpotViewable(spotId);
  logEvent('info', 'Spot Definitions', `registerSpotViewable(${spotId})`);
},

registerSpotClicked(spotId: string): void {
  Ci360.registerSpotClicked(spotId);
  logEvent('info', 'Spot Definitions', `registerSpotClicked(${spotId})`);
},

async loadSpotData(spotId: string): Promise<string> {
  try {
    const result = await Ci360.loadSpotData(spotId, null);
    logEvent('success', 'Spot Definitions', `loadSpotData(${spotId}) ok`);
    return result;
  } catch (e) {
    logEvent('error', 'Spot Definitions', `loadSpotData(${spotId}) failed: ${String(e)}`);
    throw e;
  }
},
```

3. `src/screens/SpotDefinitionsScreen.tsx`:

```ts
<Pressable
  onPress={() => {
    CI360SDK.registerSpotViewable(spotId);
    setResult('Viewable registered');
  }}>
  <Text>Viewable</Text>
</Pressable>
<Pressable
  onPress={() => {
    CI360SDK.registerSpotClicked(spotId);
    setResult('Clicked registered');
  }}>
  <Text>Clicked</Text>
</Pressable>
<Pressable
  onPress={async () => {
    try {
      const data = await CI360SDK.loadSpotData(spotId);
      setResult(data);
    } catch (e) {
      setResult(`Error: ${String(e)}`);
    }
  }}>
  <Text>Load Spot Data</Text>
</Pressable>
```

</details>

[Back to Top](#back-to-top)

---

### Example: Diagnostics SDK Values

<details><summary>Click to expand</summary>

**Using the Native Android SDK (Kotlin):**

```kotlin
val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
column.addView(
    Style.cardGroup(
        this,
        Style.valueRow(this, "App Version", sdkValue { collector.getApplicationVersion() }, selectable = true),
        Style.valueRow(this, "Tenant ID", sdkValue { collector.getTenantID() }, selectable = true),
        Style.valueRow(this, "Tag Server", sdkValue { collector.getTagServer() }, selectable = true),
        Style.valueRow(this, "Device ID", sdkValue { collector.getDeviceID() }, selectable = true),
        Style.valueRow(this, "CI 360 ID", sdkValue { collector.getCi360Id() }, selectable = true),
        Style.valueRow(this, "Session ID", sdkValue { collector.getSessionID() }, selectable = true),
        Style.valueRow(this, "Load ID", sdkValue { collector.getLoadID() }, selectable = true),
    ),
)
```

See `../ci360-android-app/app/src/main/java/com/example/ci360simple/MainActivity.kt`.

**Using React Native with TypeScript:**

1. Native module bridge — each getter is a callback-style method (no native promise support for
   these), e.g.:

```java
@ReactMethod
public void getDeviceID(Callback callback) {
  callback.invoke(readSdkValue(() -> SASCollector.getInstance().getDeviceID()));
}

@ReactMethod
public void getSessionID(Callback callback) {
  callback.invoke(readSdkValue(() -> SASCollector.getInstance().getSessionID()));
}
```

See `mobile-sdk-react-native/android/src/main/java/com/mobilesdkreactnative/MobileSdkReactNativeModule.java`.

2. `src/sdk.ts` wraps each callback getter in a promise once, via `asPromise()`:

```ts
function asPromise<T>(getter: (cb: (value: T) => void) => void): Promise<T> {
  return new Promise((resolve) => getter(resolve));
}

// ...
tenantId(): Promise<string> {
  return asPromise(Ci360.getTenantID);
},
deviceId(): Promise<string> {
  return asPromise(Ci360.getDeviceID);
},
ci360Id(): Promise<string> {
  return asPromise(Ci360.getCi360Id);
},
sessionId(): Promise<string> {
  return asPromise(Ci360.getSessionID);
},
loadId(): Promise<string> {
  return asPromise(Ci360.getLoadID);
},
```

3. `src/screens/DiagnosticsScreen.tsx` fetches them all in parallel:

```ts
const [applicationVersion, tenantId, tagServer, deviceId, ci360Id, sessionId, loadId] = await Promise.all([
  CI360SDK.applicationVersion(),
  CI360SDK.tenantId(),
  CI360SDK.tagServer(),
  CI360SDK.deviceId(),
  CI360SDK.ci360Id(),
  CI360SDK.sessionId(),
  CI360SDK.loadId(),
]);
```

</details>

[Back to Top](#back-to-top)

---
