# CI 360 SDK Integration Cookbook — Flutter iOS vs. Native iOS

Working with the Flutter iOS and CI360 Mobile SDK means calling the exact same
`SASCollector` operations the native iOS sample app calls directly — just routed through the
`mobile_sdk_flutter` plugin's platform channel instead of a Swift import. This cookbook walks
through each SDK capability side by side: the real Swift call site from the native iOS sample
app (`ci360-ios-app`), and the real Dart call site from this Flutter app (`ci360-flutter-ios-app`),
from the plugin's platform-channel plumbing down to the screen that triggers it.

## Table of Contents

<a name="back-to-top"></a>

1. [Initialize SDK](#expand-initialize-sdk)
2. [Reset Device ID](#expand-reset-device-id)
3. [New Session](#expand-new-session)
4. [Disable SDK](#expand-disable-sdk)
5. [Detach Identity / Detach & Re-Initialize](#expand-detach-identity)
6. [Profile: Identity Attach](#expand-profile-identity-attach)
7. [Custom Events (addAppEvent)](#expand-custom-events)
8. [Page Tracking (newPage)](#expand-page-tracking)
9. [Product View & Cart Events](#expand-product-view-cart-events)
10. [Content: Interstitial, Inline & Data-Only Spots](#expand-content-spots)
11. [Search: JSON & HTML Spots](#expand-search)
12. [Diagnostics: Device ID, Session ID & Tenant Info](#expand-diagnostics)
13. [Location & Geofence Monitoring](#expand-location-geofence)
14. [Notifications: Device Token Registration](#expand-notifications)
15. [Server-Side Visitor Events API](#expand-server-side-events)
16. [Server-Side Content API](#expand-server-side-content)

## Framework Versions

| Platform | Version | Source |
|---|---|---|
| Native iOS deployment target | iOS 16.0 | `-target "$(uname -m)-apple-ios16.0-simulator"` in `ci360-ios-app/scripts/build_simulator.sh` |
| Native iOS language | Swift (SwiftUI, `-parse-as-library`) | `ci360-ios-app/Sources/*.swift` |
| Flutter / Dart SDK | `^3.12.2` | `environment.sdk` in `pubspec.yaml` |
| Flutter iOS deployment target | iOS 15.0 | `IPHONEOS_DEPLOYMENT_TARGET` in `ios/Runner.xcodeproj/project.pbxproj` |
| Flutter iOS platform/plugin Swift version | Swift 5.0 | `SWIFT_VERSION` in `ios/Runner.xcodeproj/project.pbxproj` |

## Functionality Comparisons

### Example: Initialize SDK

<details><summary>Click to expand</summary>

<a name="expand-initialize-sdk"></a>

Starts CI 360 collection for the configured tenant. Both apps only initialize when the user taps
an explicit "Initialize CI 360" action rather than auto-initializing on launch.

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

Called from the Home screen's "Initialize CI 360" row:

```swift
// Sources/Shell.swift
CI360SDK.initialize(tenantId: config.tenantId, appId: config.appId, tagServer: config.tagServer.isEmpty ? "" : state.mobileTagServer(config.tagServer))
state.toast("Initialize called")
```

**Using Flutter with Dart:**

1. The plugin's method channel exposes a generic `executeOperation` call
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter_method_channel.dart`):

   ```dart
   @override
   Future<Map<String, dynamic>> executeOperation(
     String operation,
     Map<String, dynamic> inputs,
   ) async {
     final result = await methodChannel.invokeMapMethod<String, dynamic>(
       'executeOperation',
       {'operation': operation, 'inputs': inputs},
     );
     return result ?? <String, dynamic>{};
   }
   ```

2. `lib/sdk.dart`'s `CI360SDK` wraps that channel call with the `sdk.initialize` operation:

   ```dart
   static Future<bool> initialize({required String tenantId, required String appId, required String tagServer}) async {
     _ensureRuntimeHostRegistered();
     final result = await _sdk.executeOperation('sdk.initialize', {
       'tenant': {'tenantId': tenantId, 'appId': appId, 'tagServer': tagServer},
     });
     final success = result['success'] == true;
     isInitialized = success;
     return success;
   }
   ```

3. The Home screen calls the wrapper the same way the native app calls `CI360SDK.initialize`:

   ```dart
   // lib/shell.dart, HomeScreen
   final success = await CI360SDK.initialize(
     tenantId: config.tenantId,
     appId: config.appId,
     tagServer: config.tagServer.isEmpty ? '' : state.mobileTagServer(config.tagServer),
   );
   state.toast('Initialize called');
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Reset Device ID

<details><summary>Click to expand</summary>

<a name="expand-reset-device-id"></a>

Resets the CI 360-generated device identifier for this install.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func resetDeviceID() {
    SASCollector.resetDeviceId()
}
```

```swift
// Sources/Shell.swift, HomeScreen
CI360SDK.resetDeviceID()
state.toast("Device ID reset")
state.log("CI 360", "Device ID reset", .success)
```

**Using Flutter with Dart:**

1. `lib/sdk.dart` forwards straight to the plugin:

   ```dart
   static Future<void> resetDeviceId() => _sdk.resetDeviceId();
   ```

2. The plugin translates it into the canonical `sdk.device-id.reset` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> resetDeviceId() {
     return executeOperation('sdk.device-id.reset', {}).then((_) {});
   }
   ```

3. The Home screen calls it the same way:

   ```dart
   // lib/shell.dart, HomeScreen
   await CI360SDK.resetDeviceId();
   state.toast('Device ID reset');
   state.log('CI 360', 'Device ID reset', DebugLevel.success);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: New Session

<details><summary>Click to expand</summary>

<a name="expand-new-session"></a>

Restarts SDK collection (shutdown then re-initialize) without changing the current identity.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func newSession(tenantId: String, appId: String, tagServer: String) {
    SASCollector.shutdown()
    initialize(tenantId: tenantId, appId: appId, tagServer: tagServer)
}
```

```swift
// Sources/Shell.swift, HomeScreen
CI360SDK.newSession(tenantId: config?.tenantId ?? "", appId: config?.appId ?? "", tagServer: config.map { state.mobileTagServer($0.tagServer) } ?? "")
state.toast("New session started")
```

**Using Flutter with Dart:**

1. `lib/sdk.dart` mirrors the same shutdown-then-initialize sequence, reusing the platform-channel
   `shutdown()` and `initialize()` calls documented above:

   ```dart
   static Future<bool> newSession({required String tenantId, required String appId, required String tagServer}) async {
     await _sdk.shutdown();
     return initialize(tenantId: tenantId, appId: appId, tagServer: tagServer);
   }
   ```

2. Called from the Home screen the same way:

   ```dart
   // lib/shell.dart, HomeScreen
   await CI360SDK.newSession(
     tenantId: config?.tenantId ?? '',
     appId: config?.appId ?? '',
     tagServer: config != null ? state.mobileTagServer(config.tagServer) : '',
   );
   state.toast('New session started');
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Disable SDK

<details><summary>Click to expand</summary>

<a name="expand-disable-sdk"></a>

Turns off CI 360 collection for the rest of the app session (`Settings` tab, "Disable SDK" row).

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func shutdown() {
    SASCollector.shutdown()
    isInitialized = false
}
```

```swift
// Sources/Shell.swift, SettingsScreen
CI360SDK.shutdown()
state.toast("SDK shutdown called")
state.log("CI 360", "SDK shutdown called", .success)
```

**Using Flutter with Dart:**

1. `lib/sdk.dart`:

   ```dart
   static Future<void> shutdown() async {
     await _sdk.shutdown();
     isInitialized = false;
   }
   ```

2. The plugin maps it to the canonical `sdk.shutdown` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> shutdown() {
     return executeOperation('sdk.shutdown', {}).then((_) {});
   }
   ```

3. Called from the Settings screen:

   ```dart
   // lib/shell.dart, SettingsScreen
   await CI360SDK.shutdown();
   state.toast('SDK shutdown called');
   state.log('CI 360', 'SDK shutdown called', DebugLevel.success);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Detach Identity / Detach & Re-Initialize

<details><summary>Click to expand</summary>

<a name="expand-detach-identity"></a>

Clears the current CI 360 identity on this device. "Detach & Re-Initialize" runs the same detach
and then immediately re-initializes collection; both apps share one screen for the two variants.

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

```swift
// Sources/SdkControlScreens.swift, DetachIdentityScreen
CI360SDK.detachIdentity(reinitialize: reinitialize) { success in
    DispatchQueue.main.async {
        let message = "\(title) \(success ? "succeeded" : "failed")"
        state.toast(message)
        state.log("CI 360", message, success ? .success : .error)
    }
}
```

**Using Flutter with Dart:**

1. `lib/sdk.dart` handles the reinitialize branch on the Dart side, same as the native `SDK.swift`
   does on the Swift side:

   ```dart
   static Future<bool> detachIdentity({bool reinitialize = false, String? tenantId, String? appId, String? tagServer}) async {
     final success = await _sdk.detachIdentity();
     if (reinitialize && success) {
       await initialize(tenantId: tenantId ?? '', appId: appId ?? '', tagServer: tagServer ?? '');
     }
     return success;
   }
   ```

2. The plugin maps the plain detach to the canonical `sdk.identity.detach` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<bool> detachIdentity() {
     return executeOperation('sdk.identity.detach', {})
         .then((result) => result['success'] == true);
   }
   ```

3. Called from the shared Detach screen:

   ```dart
   // lib/screens_sdk_control.dart, DetachIdentityScreen
   final success = await CI360SDK.detachIdentity(
     reinitialize: reinitialize,
     tenantId: config?.tenantId,
     appId: config?.appId,
     tagServer: config != null ? state.mobileTagServer(config.tagServer) : null,
   );
   final message = '$title ${success ? "succeeded" : "failed"}';
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Profile: Identity Attach

<details><summary>Click to expand</summary>

<a name="expand-profile-identity-attach"></a>

Associates a known identity (e.g. a customer ID) with the current CI 360 visitor.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func identify(type: String, value: String, completion: @escaping (Bool, String?) -> Void) {
    SASCollector.identity(value, withType: type, withCompletion: completion)
}
```

```swift
// Sources/SdkControlScreens.swift, ProfileScreen
CI360SDK.identify(type: type, value: value) { success, message in
    DispatchQueue.main.async {
        let logMessage = "Identity \(success ? "succeeded" : "failed"): \(type)" + (message.map { " (\($0))" } ?? "")
        state.toast(logMessage)
        state.log("Profile", logMessage, success ? .success : .error)
    }
}
```

**Using Flutter with Dart:**

1. `lib/sdk.dart`:

   ```dart
   static Future<bool> identify(String type, String value) => _sdk.identity(value, type);
   ```

2. The plugin maps it to the canonical `sdk.identity.attach` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<bool> identity(String value, String type) {
     return executeOperation('sdk.identity.attach', {
       'identityValue': value,
       'identityType': type,
     }).then((result) => result['success'] == true);
   }
   ```

3. Called from the Profile screen:

   ```dart
   // lib/screens_sdk_control.dart, ProfileScreen
   final success = await CI360SDK.identify(type, value);
   final message = 'Identity ${success ? "succeeded" : "failed"}: $type';
   state.toast(message);
   state.log('Profile', message, success ? DebugLevel.success : DebugLevel.error);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Custom Events (addAppEvent)

<details><summary>Click to expand</summary>

<a name="expand-custom-events"></a>

Sends a named app event with a map of string attributes.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func addAppEvent(name: String, attributes: [String: String]) {
    SASCollector.addAppEvent(name, data: attributes)
}
```

```swift
// Sources/EventsScreens.swift, CustomEventScreen
CI360SDK.addAppEvent(name: name, attributes: parsed)
state.toast("Sent event: \(name)")
state.log("Events", "Sent event: \(name)", .success)
```

**Using Flutter with Dart:**

1. `lib/sdk.dart`:

   ```dart
   static Future<void> addAppEvent(String name, Map<String, dynamic> attributes) => _sdk.addAppEvent(name, attributes);
   ```

2. The plugin maps it to the canonical `sdk.event.send` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> addAppEvent(String eventKey, Map<String, dynamic>? data) {
     return executeOperation('sdk.event.send', {
       'eventName': eventKey,
       'attributes': data ?? <String, dynamic>{},
     }).then((_) {});
   }
   ```

3. Called from the Custom Event screen:

   ```dart
   // lib/screens_events.dart, CustomEventScreen
   await CI360SDK.addAppEvent(name, attributes);
   state.toast('Sent event: $name');
   state.log('Events', 'Sent event: $name', DebugLevel.success);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Page Tracking (newPage)

<details><summary>Click to expand</summary>

<a name="expand-page-tracking"></a>

Tracks a page view by URI, CI 360's equivalent of a screen/page-view event.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func newPage(_ uri: String) {
    SASCollector.newPage(uri)
}
```

```swift
// Sources/EventsScreens.swift, NewPageEventScreen
CI360SDK.newPage(page)
state.toast("Tracked page: \(page)")
state.log("Events", "Tracked page: \(page)", .success)
```

**Using Flutter with Dart:**

1. `lib/sdk.dart`:

   ```dart
   static Future<void> newPage(String uri) => _sdk.newPage(uri);
   ```

2. The plugin maps it to the canonical `sdk.page.track` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> newPage(String uri) {
     return executeOperation('sdk.page.track', {'uri': uri}).then((_) {});
   }
   ```

3. Called from the newPage Event screen:

   ```dart
   // lib/screens_events.dart, NewPageEventScreen
   await CI360SDK.newPage(uri);
   state.toast('Tracked page: $uri');
   state.log('Events', 'Tracked page: $uri', DebugLevel.success);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Product View & Cart Events

<details><summary>Click to expand</summary>

<a name="expand-product-view-cart-events"></a>

Sends a "product view" app event, and separately a cart-item event built via the SDK's dedicated
cart-event type rather than a plain attribute map.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/SDK.swift
static func addCartEvent(name: String, cartItem: [String: String]) {
    let event = SASCollectorEvent(key: name)
    _ = event.addCartItem(cartItem)
    SASCollector.addAppEvent(event)
}
```

```swift
// Sources/EventsScreens.swift, ProductViewCartEventScreen
CI360SDK.addCartEvent(name: name, cartItem: parsed)
state.toast("Sent cart event: \(name)")
state.log("Cart Event", "Sent cart event: \(name)", .success)
```

**Using Flutter with Dart:**

1. `lib/sdk.dart`:

   ```dart
   static Future<void> addCartEvent(String name, Map<String, dynamic> attributes, Map<String, dynamic> cartItem) =>
       _sdk.sendCartEvent(name, attributes, cartItem);
   ```

2. The plugin maps it to the canonical `sdk.event.cart.send` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> sendCartEvent(
     String eventKey,
     Map<String, dynamic> attributes,
     Map<String, dynamic> cartItem,
   ) {
     return executeOperation('sdk.event.cart.send', {
       'eventName': eventKey,
       'attributes': attributes,
       'cartItem': cartItem,
     }).then((_) {});
   }
   ```

3. Called from the Product View / Cart Event screen:

   ```dart
   // lib/screens_events.dart, ProductViewCartEventScreen
   await CI360SDK.addCartEvent(name, const {}, item);
   state.toast('Sent cart event: $name');
   state.log('Cart Event', 'Sent cart event: $name', DebugLevel.success);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Content: Interstitial, Inline & Data-Only Spots

<details><summary>Click to expand</summary>

<a name="expand-content-spots"></a>

The Content screen exercises three spot types: an interstitial ad shown full-screen, an inline ad
embedded in the layout, and a data-only spot whose raw content string the app renders itself.

**Using the Native iOS SDK (Swift):**

Data-only spots go through the shared spot-loading helper:

```swift
// Sources/SDK.swift
static func loadSpotData(spotId: String, completion: @escaping (String?, String?) -> Void) {
    let handler = SpotLoader(completion: completion)
    spotLoaders.append(handler)
    SASCollector.loadSpotData(spotId, withCompletionHandler: handler)
}

static func registerSpotViewable(_ spotId: String) {
    SASCollector.registerSpotViewable(with: spotId)
}
```

```swift
// Sources/ContentSearchScreens.swift, ContentScreen
CI360SDK.loadSpotData(spotId: spots.contentDataOnly) { data, error in
    if let data {
        dataOnlyResponse = data
        CI360SDK.registerSpotViewable(spots.contentDataOnly)
        state.log("Content", "registerSpotViewable() called", .success)
    } else {
        state.log("Content", error ?? "No content", .warning)
    }
}
```

Interstitial and inline spots use the SDK's own ad view types directly (SwiftUI wraps
`SASCollectorUIAdView` in a `UIViewRepresentable`):

```swift
// Sources/ContentSearchScreens.swift, ContentScreen
let ad = SASCollectorInterstitialAd(spotId: spots.contentInterstitial, withTags: nil)
ad?.delegate = callbacks
interstitial = ad
ad?.load()
```

```swift
// Sources/ContentSearchScreens.swift, InlineSpotView.makeUIView
let view = SASCollectorUIAdView(for: host, withFrame: CGRect(x: 0, y: 0, width: 320, height: 220), withSpotId: spotId, withTags: nil)!
view.delegate = context.coordinator
view.load()
```

**Using Flutter with Dart:**

1. Data-only spots go through `lib/sdk.dart`:

   ```dart
   static Future<String> loadSpotData(String spotId) => _sdk.loadSpotData(spotId, const {});
   static Future<void> registerSpotViewable(String spotId) => _sdk.registerSpotViewable(spotId);
   ```

2. The plugin maps `loadSpotData` to the canonical `sdk.content.load` operation, and
   `registerSpotViewable` to `sdk.spot.signal` (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<String> loadSpotData(String spotId, Map<String, dynamic>? attrs) {
     return executeOperation('sdk.content.load', {
       'spotId': spotId,
       'attributes': attrs ?? <String, dynamic>{},
     }).then((result) => result['content']?.toString() ?? '');
   }

   Future<void> _signalSpot(String spotId, String signal, [...]) {
     return executeOperation('sdk.spot.signal', {
       'spotId': spotId,
       'signal': signal,
       // ...taskId/creativeId/recGroup/requestId when provided
     }).then((_) {});
   }
   ```

3. Called from the Content screen the same way as the native app:

   ```dart
   // lib/screens_content_search.dart, ContentScreen
   final data = await CI360SDK.loadSpotData(spots.contentDataOnly);
   setState(() => _dataOnlyResponse = data.isEmpty ? 'No content for spot' : data);
   await CI360SDK.registerSpotViewable(spots.contentDataOnly);
   ```

4. Interstitial and inline spots skip the method channel entirely and use platform views
   registered by the plugin (`mobile_sdk_flutter/ios/Classes/MobileSdkFlutterPlugin.m`,
   `registerViewFactory:withId:@"interstitialAdView"` / `@"inlineAdView"`), exposed to Dart as:

   ```dart
   // lib/screens_content_search.dart, ContentScreen
   SASCollectorInterstitialAdView(
     spotID: spots.contentInterstitial,
     onCreated: (controller) => _interstitialController = controller,
   ),
   // ...
   await _interstitialController?.showAd();
   ```

   ```dart
   SASCollectorInlineAdView(
     spotID: spots.contentInline,
     onCreated: (_) => state.log('Content', 'Inline spot loaded', DebugLevel.success),
   ),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Search: JSON & HTML Spots

<details><summary>Click to expand</summary>

<a name="expand-search"></a>

Loads a search spot's raw content and renders it — a JSON spot is pretty-printed as text, an HTML
spot is rendered in a web view. Both reuse the same `loadSpotData` / `registerSpotViewable` /
`registerSpotClicked` calls as the Content screen, just with different spot IDs and rendering.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/ContentSearchScreens.swift, SearchScreen
CI360SDK.loadSpotData(spotId: spots.searchJson) { data, error in
    if let data {
        jsonResponse = prettyJson(data)
        CI360SDK.registerSpotViewable(spots.searchJson)
        state.log("Search", "JSON spot rendered and viewable registered", .success)
    } else {
        state.log("Search", error ?? "No content", .warning)
    }
}
```

```swift
// Sources/ContentSearchScreens.swift, SearchScreen (HTML spot)
CI360SDK.loadSpotData(spotId: spots.searchHtml) { data, error in
    if let data {
        htmlContent = looksLikeHtml(data) ? data : "<pre>\(data.htmlEscaped)</pre>"
        CI360SDK.registerSpotViewable(spots.searchHtml)
    }
}
```

**Using Flutter with Dart:**

1. Same `loadSpotData` / `registerSpotViewable` wrappers described in the Content example
   (`lib/sdk.dart` → `mobile_sdk_flutter/lib/mobile_sdk_flutter.dart` → `sdk.content.load` /
   `sdk.spot.signal`).

2. Called from the Search screen for the JSON spot:

   ```dart
   // lib/screens_content_search.dart, SearchScreen
   final data = await CI360SDK.loadSpotData(spots.searchJson);
   setState(() => _jsonResponse = prettyJson(data));
   await CI360SDK.registerSpotViewable(spots.searchJson);
   state.log('Search', 'JSON spot rendered and viewable registered', DebugLevel.success);
   ```

3. And for the HTML spot, rendered into a `WebViewController` instead of `SelectableText`:

   ```dart
   // lib/screens_content_search.dart, SearchScreen
   final data = await CI360SDK.loadSpotData(spots.searchHtml);
   final html = looksLikeHtml(data) ? data : '<pre>${data.replaceAll('&', '&amp;').replaceAll('<', '&lt;')}</pre>';
   await _webController.loadHtmlString(html);
   await CI360SDK.registerSpotViewable(spots.searchHtml);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Diagnostics: Device ID, Session ID & Tenant Info

<details><summary>Click to expand</summary>

<a name="expand-diagnostics"></a>

Reads back SDK-side values for display: app version, tenant ID, tag server, device ID, CI 360 ID,
session ID, and load ID. Both apps guard these reads behind an "SDK initialized" check since the
underlying getters are unsafe before `initialize()`.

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

```swift
// Sources/FeatureScreens.swift, DiagnosticsScreen
Style.valueRow(label: "Device ID", value: CI360SDK.value { CI360SDK.deviceID() }, selectable: true),
Style.valueRow(label: "CI 360 ID", value: CI360SDK.value { CI360SDK.ci360Id() }, selectable: true),
Style.valueRow(label: "Session ID", value: CI360SDK.value { CI360SDK.sessionID() }, selectable: true),
```

**Using Flutter with Dart:**

1. `lib/sdk.dart` exposes the matching getters:

   ```dart
   static Future<String?> deviceId() => _sdk.getDeviceId();
   static Future<String?> tenantId() => _sdk.getTenantId();
   static Future<String?> tagServer() => _sdk.getTagServer();
   static Future<String?> applicationVersion() => _sdk.getApplicationVersion();
   static Future<String?> ci360Id() => _sdk.getCi360Id();
   static Future<String?> sessionId() => _sdk.getSessionId();
   static Future<String?> loadId() => _sdk.getLoadId();
   ```

2. Each one routes through a shared diagnostics-read operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<String> getDeviceId() {
     return _diagnosticString('deviceId');
   }

   Future<String> _diagnosticString(String key) => executeOperation(
         'sdk.diagnostics.read',
         const <String, dynamic>{},
       ).then((result) => result[key]?.toString() ?? '');
   ```

3. The Diagnostics screen reads them through the same `value()` fallback helper the native app
   uses:

   ```dart
   // lib/screens_features.dart, DiagnosticsScreen
   v['Device ID'] = await CI360SDK.value(CI360SDK.deviceId);
   v['CI 360 ID'] = await CI360SDK.value(CI360SDK.ci360Id);
   v['Session ID'] = await CI360SDK.value(CI360SDK.sessionId);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Location & Geofence Monitoring

<details><summary>Click to expand</summary>

<a name="expand-location-geofence"></a>

Starts or stops CI 360 location and geofence monitoring, gated on the OS location permission
being granted first.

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

```swift
// Sources/FeatureScreens.swift, LocationScreen
Style.primaryButton("Start monitoring") {
    let authorization = manager.authorizationStatus
    guard authorization == .authorizedWhenInUse || authorization == .authorizedAlways else {
        manager.requestWhenInUseAuthorization()
        return
    }
    CI360SDK.startMonitoringLocation()
    state.toast("Requested location monitoring")
},
```

**Using Flutter with Dart:**

1. `lib/sdk.dart`:

   ```dart
   static Future<void> startMonitoringLocation() => _sdk.startMonitoringLocation();
   static Future<void> disableLocationMonitoring() => _sdk.disableLocationMonitoring();
   ```

2. The plugin maps both to the canonical `sdk.location.monitor` operation, toggled by an
   `enabled` flag (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> startMonitoringLocation() async {
     return executeOperation('sdk.location.monitor', {'enabled': true}).then((_) {});
   }

   Future<void> disableLocationMonitoring() {
     return executeOperation('sdk.location.monitor', {'enabled': false}).then((_) {});
   }
   ```

3. Called from the Location screen, using `permission_handler` for the OS permission check in
   place of `CLLocationManager`:

   ```dart
   // lib/screens_features.dart, LocationScreen
   Style.primaryButton('Start monitoring', () async {
     final status = await Permission.locationWhenInUse.status;
     if (!status.isGranted) {
       await Permission.locationWhenInUse.request();
       return;
     }
     await CI360SDK.startMonitoringLocation();
     state.toast('Requested location monitoring');
   }),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Notifications: Device Token Registration

<details><summary>Click to expand</summary>

<a name="expand-notifications"></a>

Registers (or unregisters) a push/device token with CI 360's mobile messaging so the platform can
target this device.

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

```swift
// Sources/FeatureScreens.swift, NotificationsScreen
CI360SDK.registerForMobileMessages(token: value) { success in
    state.toast(success ? "Token registered" : "Token registration failed")
    state.log("Notifications", success ? "Token registered" : "Token registration failed", success ? .success : .error)
}
```

**Using Flutter with Dart:**

1. `lib/sdk.dart`:

   ```dart
   static Future<void> registerForMobileMessages(String token) => _sdk.registerForMobileMessages(token);
   ```

2. The plugin maps it to the canonical `sdk.messaging.register` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> registerForMobileMessages(String token) {
     return executeOperation('sdk.messaging.register', {'deviceToken': token}).then((_) {});
   }
   ```

3. Called from the Notifications screen:

   ```dart
   // lib/screens_features.dart, NotificationsScreen
   await CI360SDK.registerForMobileMessages(token);
   state.toast('Token registered');
   state.log('Notifications', 'Token registered', DebugLevel.success);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Visitor Events API

<details><summary>Click to expand</summary>

<a name="expand-server-side-events"></a>

Sends a visitor "load" event directly to CI 360's server-side REST gateway over plain HTTP —
independent of the on-device SDK, useful for server-to-server or batch scenarios. Both apps build
the same request shape and skip the SDK plugin entirely for this one.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/ServerSide.swift
static func loadEvent(uri: String, appId: String) -> String {
    let iso = ISO8601DateFormatter()
    iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    let event: [String: Any] = [
        "eventName": "load",
        "channel": "mobile",
        "uri": uri.trimmingCharacters(in: .whitespaces),
        "clientTime": iso.string(from: Date()),
        "mobile": ["appId": appId.trimmingCharacters(in: .whitespaces)],
    ]
    let data = (try? JSONSerialization.data(withJSONObject: event)) ?? Data()
    return String(data: data, encoding: .utf8) ?? "{}"
}
```

```swift
// Sources/ServerScreens.swift, ServerEventsScreen
let result = try state.serverSideClient.sendVisitorEvent(config: config, visitorId: visitor, uri: requestUri, appId: appId)
response = "HTTP \(result.status)\n\(result.body)"
```

**Using Flutter with Dart:**

1. `lib/server_side.dart` builds the identical event body, using the `http` package instead of
   `URLSession`:

   ```dart
   static String loadEvent(String uri, String appId) {
     return jsonEncode({
       'eventName': 'load',
       'channel': 'mobile',
       'uri': uri.trim(),
       'clientTime': DateTime.now().toUtc().toIso8601String(),
       'mobile': {'appId': appId.trim()},
     });
   }
   ```

2. `ServerSideClient.sendVisitorEvent` POSTs it with the same headers as the native client:

   ```dart
   Future<ServerResponse> sendVisitorEvent(ServerConfig config, String visitorId, String uri, String appId) async {
     final response = await http.post(
       Uri.parse(ServerSideContract.visitorEventsUrl(config, visitorId)),
       headers: {
         'Accept': 'application/json, text/html, */*',
         'Authorization': 'Bearer ${config.bearerToken.trim()}',
         'Content-Type': 'application/x-ndjson',
       },
       body: ServerSideContract.loadEvent(uri, appId),
     );
     return ServerResponse(response.statusCode, response.body);
   }
   ```

3. Called from the Server-Side APIs screen:

   ```dart
   // lib/screens_server.dart, ServerEventsScreen
   final result = await state.serverSideClient.sendVisitorEvent(config, visitor, uri.text.trim(), appId);
   setState(() => response = 'HTTP ${result.status}\n${result.body}');
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Content API

<details><summary>Click to expand</summary>

<a name="expand-server-side-content"></a>

Fetches personalized spot content directly from the server-side gateway for a given identity —
the server-side counterpart to `loadSpotData` in the on-device SDK.

**Using the Native iOS SDK (Swift):**

```swift
// Sources/ServerSide.swift
static func contentURL(_ config: ServerConfig, idType: String, idValue: String, spotKey: String) -> String {
    "\(gateway(config.gatewayHost))/t/content/\(segment(config.externalTenantId))/id_type=\(segment(idType))/id_value=\(segment(idValue))/spotkey=\(segment(spotKey))"
}
```

```swift
// Sources/ServerScreens.swift, ServerContentScreen
let result = try state.serverSideClient.fetchContent(config: config, idType: identityType, idValue: idValue, spotKey: spots.serverSideContent)
response = "HTTP \(result.status)\n\(result.body)"
```

**Using Flutter with Dart:**

1. `lib/server_side.dart` builds the identical URL shape:

   ```dart
   static String contentUrl(ServerConfig config, String idType, String idValue, String spotKey) =>
       '${_gateway(config.gatewayHost)}/t/content/${Uri.encodeComponent(config.externalTenantId.trim())}/id_type=${Uri.encodeComponent(idType)}/id_value=${Uri.encodeComponent(idValue)}/spotkey=${Uri.encodeComponent(spotKey)}';
   ```

2. `ServerSideClient.fetchContent` issues the GET:

   ```dart
   Future<ServerResponse> fetchContent(ServerConfig config, String idType, String idValue, String spotKey) async {
     final response = await http.get(
       Uri.parse(ServerSideContract.contentUrl(config, idType, idValue, spotKey)),
       headers: {
         'Accept': 'application/json, text/html, */*',
         'Authorization': 'Bearer ${config.bearerToken.trim()}',
       },
     );
     return ServerResponse(response.statusCode, response.body);
   }
   ```

3. Called from the Server-Side Content screen:

   ```dart
   // lib/screens_server.dart, ServerContentScreen
   final result = await state.serverSideClient.fetchContent(config, identityType.text, idValue, spots.serverSideContent);
   setState(() => response = 'HTTP ${result.status}\n${result.body}');
   ```

[Back to Top](#back-to-top)

</details>
