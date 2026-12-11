<a name="back-to-top"></a>

# Working with the React Native iOS and CI360 Mobile SDK

This cookbook is a side-by-side reference for every CI 360 Mobile SDK capability exercised by the two iOS sample apps in this monorepo: the native Swift/SwiftUI app (`ci360-ios-app`) and the React Native/TypeScript app (`ci360-react-native-ios-app`). For each capability it shows the native `SASCollector` call site next to the equivalent React Native call — first through the native-module bridge (`mobile-sdk-react-native`), then through the TypeScript wrapper and the UI screen that actually invokes it in this app — so a developer adding CI 360 to their own React Native iOS app can see exactly what changes on each side. Every snippet below is copied or trivially trimmed from the real source files in this repo; none of it is invented.

Where the two apps genuinely diverge (for example, the React Native bridge has no dedicated cart-event API, and its Location screen doesn't gate on a runtime permission check yet), that divergence is called out explicitly rather than papered over.

## Table of Contents

- [Framework Versions](#framework-versions)
- [Functionality Comparisons](#functionality-comparisons)
  - [Example: Initialize the SDK](#example-initialize-the-sdk)
  - [Example: Reset Device ID](#example-reset-device-id)
  - [Example: New Session](#example-new-session)
  - [Example: Disable the SDK](#example-disable-the-sdk)
  - [Example: Detach Identity and Re-Initialize](#example-detach-identity-and-re-initialize)
  - [Example: Profile Identity Attach](#example-profile-identity-attach)
  - [Example: Custom App Events](#example-custom-app-events)
  - [Example: Page Tracking with newPage](#example-page-tracking-with-newpage)
  - [Example: Product View and Cart Event](#example-product-view-and-cart-event)
  - [Example: Diagnostics](#example-diagnostics)
  - [Example: Location and Geofence Monitoring](#example-location-and-geofence-monitoring)
  - [Example: Notifications Device Token Registration](#example-notifications-device-token-registration)

## Framework Versions

| Component | Version |
| --- | --- |
| Native iOS deployment target (`ci360-ios-app`) | iOS 16.0 — built by invoking `swiftc` directly with target triple `<arch>-apple-ios16.0-simulator` (`scripts/build_simulator.sh`); there is no `.xcodeproj` for this app |
| React Native app's iOS deployment target (`ios/Ci360SimpleReactNative.xcodeproj`, `IPHONEOS_DEPLOYMENT_TARGET`) | 15.1 |
| React Native | 0.76.5 |
| React | 18.3.1 |
| TypeScript | 5.0.4 |
| `mobile-sdk-react-native` (vendored CI 360 bridge package) | 0.1.0 |

## Functionality Comparisons

### Example: Initialize the SDK

<details><summary>Click to expand</summary>

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func initialize(tenantId: String, appId: String, tagServer: String) {
    if !tenantId.isEmpty { SASCollector.setTenantId(tenantId) }
    if !appId.isEmpty { SASCollector.setAppId(appId) }
    if !tagServer.isEmpty { SASCollector.setTagServer(tagServer) }
    SASCollector.initializeCollection()
    isInitialized = true
}
```

Called from the Home screen's "Initialize CI 360" row (`Sources/Shell.swift`):

```swift
CI360SDK.initialize(tenantId: config.tenantId, appId: config.appId, tagServer: config.tagServer.isEmpty ? "" : state.mobileTagServer(config.tagServer))
state.toast("Initialize called")
state.log("CI 360", "Initialize called", .success)
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`) — setters plus the combined init call:

```objc
RCT_EXPORT_METHOD(setAppVersionAndInitSDK:(NSString*)appVersion) {
    NSRegularExpression *regExpr = [NSRegularExpression regularExpressionWithPattern:@"^[0-9]+\\.[0-9]+\\.[0-9]+$" options:NSRegularExpressionCaseInsensitive error:nil];
    NSRange range = [regExpr rangeOfFirstMatchInString:appVersion options:NSMatchingProgress range:NSMakeRange(0, appVersion.length)];
    if (range.location != NSNotFound) {
        [SASCollector setApplicationVersion:appVersion];
    } else {
        [SASCollector setApplicationVersion:@"0.0.1"];
    }
    [SASCollector initializeCollection];
}

RCT_EXPORT_METHOD(setTenantId:(NSString *)tenantId)
{
  [SASCollector setTenantId:tenantId];
}

RCT_EXPORT_METHOD(setTagServer:(NSString *)tagServer)
{
  [SASCollector setTagServer:tagServer];
}

RCT_EXPORT_METHOD(setAppId:(NSString *)appId)
{
  [SASCollector setAppId:appId];
}
```

2. TypeScript wrapper (`src/sdk.ts`):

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

3. UI usage (`src/screens/HomeScreen.tsx`):

```tsx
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

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func resetDeviceID() {
    SASCollector.resetDeviceId()
}
```

Called from the Home screen (`Sources/Shell.swift`):

```swift
CI360SDK.resetDeviceID()
state.toast("Device ID reset")
state.log("CI 360", "Device ID reset", .success)
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`):

```objc
RCT_EXPORT_METHOD(resetDeviceID) {
    [SASCollector resetDeviceId];
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export function resetDeviceID(): void {
  NativeMobileSdkReactNative.resetDeviceID();
}
```

3. TypeScript wrapper (`src/sdk.ts`):

```ts
resetDeviceId(): void {
  Ci360.resetDeviceID();
  logEvent('success', 'CI 360', 'Device ID reset');
},
```

4. UI usage (`src/screens/HomeScreen.tsx`):

```tsx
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

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func newSession(tenantId: String, appId: String, tagServer: String) {
    SASCollector.shutdown()
    initialize(tenantId: tenantId, appId: appId, tagServer: tagServer)
}
```

Called from the Home screen (`Sources/Shell.swift`):

```swift
CI360SDK.newSession(tenantId: config?.tenantId ?? "", appId: config?.appId ?? "", tagServer: config.map { state.mobileTagServer($0.tagServer) } ?? "")
state.toast("New session started")
state.log("CI 360", "New session started", .success)
```

**Using React Native with TypeScript:**

1. Native-module bridge — reuses the same `shutdown` export from the Initialize example (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`):

```objc
RCT_EXPORT_METHOD(shutdown)
{
  // Required before re-initializing with a different tenant -- see the Android module's
  // shutdown() for why a bare re-init after new setters never actually redirects traffic.
  [SASCollector shutdown];
}
```

2. TypeScript wrapper (`src/sdk.ts`) — shuts down, then re-runs `initialize()`:

```ts
async newSession(tenantId: string, appId: string, tagServer: string): Promise<boolean> {
  if (initialized) Ci360.shutdown();
  initialized = false;
  return this.initialize(tenantId, appId, tagServer);
},
```

3. UI usage (`src/screens/HomeScreen.tsx`):

```tsx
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

### Example: Disable the SDK

<details><summary>Click to expand</summary>

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func shutdown() {
    SASCollector.shutdown()
    isInitialized = false
}
```

Called from the Settings screen's "Disable SDK" row (`Sources/Shell.swift`):

```swift
CI360SDK.shutdown()
state.toast("SDK shutdown called")
state.log("CI 360", "SDK shutdown called", .success)
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`) — the same `shutdown` export used by New Session:

```objc
RCT_EXPORT_METHOD(shutdown)
{
  [SASCollector shutdown];
}
```

2. TypeScript wrapper (`src/sdk.ts`):

```ts
shutdown(): void {
  if (initialized) Ci360.shutdown();
  initialized = false;
  logEvent('success', 'CI 360', 'SDK shut down');
},
```

3. UI usage (`src/screens/SettingsScreen.tsx`):

```tsx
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

### Example: Detach Identity and Re-Initialize

<details><summary>Click to expand</summary>

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func detachIdentity(reinitialize: Bool, completion: @escaping (Bool) -> Void) {
    if reinitialize {
        SASCollector.shutdownAndDetachIdentity { success in
            if success { isInitialized = true }
            completion(success)
        }
    } else {
        SASCollector.detachIdentity(completion)
    }
}
```

One screen serves both "Detach Identity" and "Detach & Re-Initialize" (`Sources/SdkControlScreens.swift`):

```swift
CI360SDK.detachIdentity(reinitialize: reinitialize) { success in
    DispatchQueue.main.async {
        let message = "\(title) \(success ? "succeeded" : "failed")"
        state.toast(message)
        state.log("CI 360", message, success ? .success : .error)
    }
}
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`) — a plain detach, promise-based:

```objc
RCT_EXPORT_METHOD(detachIdentity:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject ) {
    [SASCollector detachIdentity:^(BOOL success) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (success) {
              resolve([NSNumber numberWithBool:success]);
            } else {
              reject(@"Error", @"Identity detachh failure", [NSError new]);
            }
        });

    }];
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export async function detachIdentity(): Promise<boolean> {
  try {
    const isSuccess = await NativeMobileSdkReactNative.detachIdentity();
    return isSuccess;
  } catch (e) {
    return false;
  }
}
```

3. TypeScript wrapper (`src/sdk.ts`) — the "re-initialize" behavior is composed here, on the JS side, since the bridge has no combined call:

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

4. UI usage — one shared screen for both routes, same as the native app (`src/screens/IdentityScreens.tsx`):

```tsx
function DetachScreen({reinitialize}: {reinitialize: boolean}) {
  const title = reinitialize ? 'Detach & Re-Initialize' : 'Detach Identity';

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
  // ...
}

export function DetachIdentityScreen() {
  return <DetachScreen reinitialize={false} />;
}

export function DetachReinitializeScreen() {
  return <DetachScreen reinitialize />;
}
```

</details>

[Back to Top](#back-to-top)

---

### Example: Profile Identity Attach

<details><summary>Click to expand</summary>

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func identify(type: String, value: String, completion: @escaping (Bool, String?) -> Void) {
    SASCollector.identity(value, withType: type, withCompletion: completion)
}
```

Called from the Profile screen (`Sources/SdkControlScreens.swift`):

```swift
CI360SDK.identify(type: type, value: value) { success, message in
    DispatchQueue.main.async {
        let logMessage = "Identity \(success ? "succeeded" : "failed"): \(type)" + (message.map { " (\($0))" } ?? "")
        state.toast(logMessage)
        state.log("Profile", logMessage, success ? .success : .error)
    }
}
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`):

```objc
RCT_EXPORT_METHOD(identity:(NSString *)value type:(NSString *)type resolve:(RCTPromiseResolveBlock)resolve reject:(RCTPromiseRejectBlock)reject) {
  [SASCollector identity:value withType:type completion:^(BOOL success) {

      dispatch_async(dispatch_get_main_queue(), ^{
          if (success) {
              resolve([NSNumber numberWithBool:success]);
          } else {
              reject(@"Error", @"Identity failure", nil);
          }
      });
  }];
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export async function identity(value: string, type: string): Promise<boolean> {
  try {
    const isSuccess: boolean = await NativeMobileSdkReactNative.identity(
      value,
      type
    );
    return isSuccess;
  } catch (e) {
    return false;
  }
}
```

3. TypeScript wrapper (`src/sdk.ts`):

```ts
async identify(type: string, value: string): Promise<boolean> {
  const ok = await Ci360.identity(value, type);
  logEvent(ok ? 'success' : 'error', 'Profile', `identity(${type}=${value}) -> ${ok}`);
  return ok;
},
```

4. UI usage (`src/screens/ProfileScreen.tsx`):

```tsx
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

### Example: Custom App Events

<details><summary>Click to expand</summary>

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func addAppEvent(name: String, attributes: [String: String]) {
    SASCollector.addAppEvent(name, data: attributes)
}
```

Called from the Custom Event screen (`Sources/EventsScreens.swift`):

```swift
CI360SDK.addAppEvent(name: name, attributes: parsed)
state.toast("Sent event: \(name)")
state.log("Events", "Sent event: \(name)", .success)
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`):

```objc
RCT_EXPORT_METHOD(addAppEvent: (NSString*)eventKey data:(NSDictionary*)data){
    [SASCollector addAppEvent:eventKey data:data];
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export function addAppEvent(eventKey: string, data: Object | null): void {
  NativeMobileSdkReactNative.addAppEvent(eventKey, data);
}
```

3. TypeScript wrapper (`src/sdk.ts`):

```ts
addAppEvent(eventKey: string, data: Record<string, unknown> | null): void {
  Ci360.addAppEvent(eventKey, data);
  logEvent('info', 'Events', `addAppEvent(${eventKey})`);
},
```

4. UI usage (`src/screens/EventsScreens.tsx`):

```tsx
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

### Example: Page Tracking with newPage

<details><summary>Click to expand</summary>

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func newPage(_ uri: String) {
    SASCollector.newPage(uri)
}
```

Called from the newPage Event screen (`Sources/EventsScreens.swift`):

```swift
CI360SDK.newPage(page)
state.toast("Tracked page: \(page)")
state.log("Events", "Tracked page: \(page)", .success)
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`):

```objc
RCT_EXPORT_METHOD(newPage:(NSString*)uri) {
    [SASCollector newPage:uri];
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export function newPage(uri: string): void {
  NativeMobileSdkReactNative.newPage(uri);
}
```

3. TypeScript wrapper (`src/sdk.ts`):

```ts
newPage(uri: string): void {
  Ci360.newPage(uri);
  logEvent('info', 'Events', `newPage(${uri})`);
},
```

4. UI usage (`src/screens/EventsScreens.tsx`):

```tsx
export function NewPageEventScreen() {
  const [uri, setUri] = useState('/');

  const onSend = () => {
    const trimmed = uri.trim() || '/';
    CI360SDK.newPage(trimmed);
    showToast(`Tracked page: ${trimmed}`);
  };
  // ...
}
```

</details>

[Back to Top](#back-to-top)

---

### Example: Product View and Cart Event

<details><summary>Click to expand</summary>

On the native side, a cart item is sent through a dedicated `SASCollectorEvent` builder, separate from a plain product-view app event. The React Native bridge has no equivalent cart-item API, so both the product-view and the cart event go through the same generic `addAppEvent` call on that side — a disclosed simplification, not a silent substitution (see the `NOTE` in the RN source below).

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift -- product view is a plain addAppEvent
static func addAppEvent(name: String, attributes: [String: String]) {
    SASCollector.addAppEvent(name, data: attributes)
}

// Sources/SDK.swift -- cart event uses SASCollectorEvent + addCartItem
static func addCartEvent(name: String, cartItem: [String: String]) {
    let event = SASCollectorEvent(key: name)
    _ = event.addCartItem(cartItem)
    SASCollector.addAppEvent(event)
}
```

Called from the Product View: Cart Event screen (`Sources/EventsScreens.swift`):

```swift
// Product View
CI360SDK.addAppEvent(name: name, attributes: parsed)
state.toast("Sent product view event: \(name)")

// Cart Event
CI360SDK.addCartEvent(name: name, cartItem: parsed)
state.toast("Sent cart event: \(name)")
```

**Using React Native with TypeScript:**

1. Native-module bridge — the same `addAppEvent` export used by Custom Event (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`); there is no `addCartEvent`/`addCartItem` method exported:

```objc
RCT_EXPORT_METHOD(addAppEvent: (NSString*)eventKey data:(NSDictionary*)data){
    [SASCollector addAppEvent:eventKey data:data];
}
```

2. TypeScript wrapper (`src/sdk.ts`) — again, the shared `addAppEvent` wrapper:

```ts
addAppEvent(eventKey: string, data: Record<string, unknown> | null): void {
  Ci360.addAppEvent(eventKey, data);
  logEvent('info', 'Events', `addAppEvent(${eventKey})`);
},
```

3. UI usage (`src/screens/EventsScreens.tsx`):

```tsx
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
  if (!trimmed) {
    showToast('Event name required');
    return;
  }
  const parsed = jsonToStringMap(cartItem);
  if (parsed === null || Object.keys(parsed).length === 0) {
    showToast('Cart item must contain at least one field');
    return;
  }
  // NOTE: the vendored native bridge doesn't expose a dedicated cart-event API (Flutter's
  // addCartEvent), only the generic addAppEvent -- disclosed, not silently substituted.
  CI360SDK.addAppEvent(trimmed, parsed);
  showToast(`Sent cart event: ${trimmed}`);
};
```

</details>

[Back to Top](#back-to-top)

---

### Example: Diagnostics

<details><summary>Click to expand</summary>

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func deviceID() -> String? { SASCollector.deviceId() }
static func tenantID() -> String? { SASCollector.tenantId() }
static func tagServer() -> String? { SASCollector.tagServer() }
static func applicationVersion() -> String { SASCollector.applicationVersion() }
static func ci360Id() -> String { SASCollector.getCi360Id() }
static func sessionID() -> String? { SASCollector.getSessionID() }
static func loadID() -> String? { SASCollector.getLoadID() }
```

Read back on the Diagnostics screen (`Sources/FeatureScreens.swift`):

```swift
Style.valueRow(label: "App Version", value: CI360SDK.value { CI360SDK.applicationVersion() }, selectable: true),
Style.valueRow(label: "Tenant ID", value: CI360SDK.value { CI360SDK.tenantID() }, selectable: true),
Style.valueRow(label: "Tag Server", value: CI360SDK.value { CI360SDK.tagServer() }, selectable: true),
Style.valueRow(label: "Device ID", value: CI360SDK.value { CI360SDK.deviceID() }, selectable: true),
Style.valueRow(label: "CI 360 ID", value: CI360SDK.value { CI360SDK.ci360Id() }, selectable: true),
Style.valueRow(label: "Session ID", value: CI360SDK.value { CI360SDK.sessionID() }, selectable: true),
Style.valueRow(label: "Load ID", value: CI360SDK.value { CI360SDK.loadID() }, selectable: true),
```

**Using React Native with TypeScript:**

1. Native-module bridge getters (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`) — session/load IDs are parsed out of a single session-binding parameter string:

```objc
RCT_EXPORT_METHOD(getDeviceID:(RCTResponseSenderBlock)callback) {
    NSString* deviceID = [SASCollector deviceId];
    callback(@[deviceID ?: @""]);
}

RCT_EXPORT_METHOD(getSessionID:(RCTResponseSenderBlock)callback)
{
    callback(@[[self sessionBindingValueAtIndex:1]]);
}

RCT_EXPORT_METHOD(getLoadID:(RCTResponseSenderBlock)callback)
{
    callback(@[[self sessionBindingValueAtIndex:2]]);
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export function getDeviceID(callback: (id: string) => void): void {
  NativeMobileSdkReactNative.getDeviceID((deviceID) => {
    callback(nativeString(deviceID));
  });
}
```

3. TypeScript wrapper (`src/sdk.ts`) — wraps every callback-style getter in a `Promise`:

```ts
function asPromise<T>(getter: (cb: (value: T) => void) => void): Promise<T> {
  return new Promise((resolve) => getter(resolve));
}

// ...
deviceId(): Promise<string> {
  return asPromise(Ci360.getDeviceID);
},
sessionId(): Promise<string> {
  return asPromise(Ci360.getSessionID);
},
loadId(): Promise<string> {
  return asPromise(Ci360.getLoadID);
},
```

4. UI usage (`src/screens/DiagnosticsScreen.tsx`):

```tsx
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

### Example: Location and Geofence Monitoring

<details><summary>Click to expand</summary>

The native app gates the SDK call on a `CLLocationManager` permission check; the React Native screen calls the SDK directly without a permission gate yet (`react-native-permissions` isn't installed) — disclosed in the source comment below.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func startMonitoringLocation() {
    SASCollector.startMonitoringLocation()
}

static func disableLocationMonitoring() {
    SASCollector.disableLocationMonitoring()
}
```

Called from the Location & Geofence screen (`Sources/FeatureScreens.swift`):

```swift
Style.primaryButton("Start monitoring") {
    let authorization = manager.authorizationStatus
    guard authorization == .authorizedWhenInUse || authorization == .authorizedAlways else {
        manager.requestWhenInUseAuthorization()
        state.toast("Location permission requested")
        return
    }
    CI360SDK.startMonitoringLocation()
    state.toast("Requested location monitoring")
},
Style.dangerButton("Stop monitoring") {
    CI360SDK.disableLocationMonitoring()
    state.toast("Stopped location monitoring")
},
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`):

```objc
RCT_EXPORT_METHOD(startMonitoringLocation) {
    [SASCollector startMonitoringLocation];
}


RCT_EXPORT_METHOD(disableLocationMonitoring) {
    [SASCollector disableLocationMonitoring];
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export function startMonitoringLocation(): void {
  NativeMobileSdkReactNative.startMonitoringLocation();
}

export function disableLocationMonitoring(): void {
  NativeMobileSdkReactNative.disableLocationMonitoring();
}
```

3. TypeScript wrapper (`src/sdk.ts`):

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

4. UI usage (`src/screens/LocationScreen.tsx`):

```tsx
<ButtonRow>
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
</ButtonRow>
```

</details>

[Back to Top](#back-to-top)

---

### Example: Notifications Device Token Registration

<details><summary>Click to expand</summary>

The native app converts a pasted token to raw `Data` and registers with a success/failure completion pair; the React Native screen calls a fire-and-forget bridge method with the raw token string.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func registerForMobileMessages(token: String, completion: @escaping (Bool) -> Void) {
    guard let data = Data(hexString: token) else {
        completion(false)
        return
    }
    SASCollector.register(forMobileMessages: data, completionHandler: { completion(true) }, failureHandler: { completion(false) })
}
```

Called from the Notifications screen (`Sources/FeatureScreens.swift`):

```swift
CI360SDK.registerForMobileMessages(token: value) { success in
    state.toast(success ? "Token registered" : "Token registration failed")
    state.log("Notifications", success ? "Token registered" : "Token registration failed", success ? .success : .error)
}
```

**Using React Native with TypeScript:**

1. Native-module bridge (`mobile-sdk-react-native/ios/MobileSdkReactNative.mm`) — converts the hex string to `NSData` itself:

```objc
RCT_EXPORT_METHOD(registerForMobileMessage:(NSString*)token) {
    if (token != nil) {
        NSData* tokenData = [self hexStrToData:token];
        [SASCollector registerForMobileMessages:tokenData completionHandler:^{
            SLogInfo(@"registerForMobileMessages  is successful.");
        } failureHandler:^{
            SLogError(@"registerForMobileMessages failed.");
        }];
    }
}
```

2. Bridge export (`mobile-sdk-react-native/src/index.tsx`):

```ts
export function registerForMobileMessage(token: string): void {
  NativeMobileSdkReactNative.registerForMobileMessage(token);
}
```

3. UI usage — this screen calls the bridge module directly rather than through the `CI360SDK` wrapper (`src/screens/NotificationsScreen.tsx`):

```tsx
import * as Ci360 from 'mobile-sdk-react-native';
import {logEvent} from '../debugLog';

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
