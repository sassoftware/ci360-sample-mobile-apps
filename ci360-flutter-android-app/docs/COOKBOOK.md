# CI 360 Mobile SDK — API Cookbook (Flutter Android vs. Native Android)

Working with the Flutter Android and CI360 Mobile SDK. This cookbook walks through every capability
exercised by the sample apps in this monorepo — SDK lifecycle, identity, events, content, search,
diagnostics, location, notifications, and the server-side gateway APIs — showing the **Native
Android (Kotlin)** call next to the **Flutter (Dart)** call for the same capability, feature by
feature. Each example is real code pulled directly from `ci360-android-app/` and
`ci360-flutter-android-app/` in this repo, not illustrative pseudo-code.

## Table of Contents

<a name="back-to-top"></a>

1. [Initialize SDK](#expand-initialize-sdk)
2. [Reset Device ID](#expand-reset-device-id)
3. [New Session](#expand-new-session)
4. [Disable SDK](#expand-disable-sdk)
5. [Detach Identity / Detach & Re-Initialize](#expand-detach-identity)
6. [Profile: Attach Identity](#expand-attach-identity)
7. [Custom Event](#expand-custom-event)
8. [Page Tracking (newPage Event)](#expand-page-tracking)
9. [Product View / Cart Event](#expand-cart-event)
10. [Content (Interstitial, Inline, Data-Only Spots)](#expand-content-spots)
11. [Search (JSON and HTML Spots)](#expand-search-spots)
12. [Diagnostics (SDK Values Retrieval)](#expand-diagnostics)
13. [Location & Geofence Monitoring](#expand-location)
14. [Notifications (Message Registration)](#expand-notifications)
15. [Server-Side Visitor Events API](#expand-server-visitor-events)
16. [Server-Side Content API](#expand-server-content)

## Framework Versions

| Stack | Component | Version | Source |
|---|---|---|---|
| Native Android | Android Gradle Plugin | 8.6.1 | `ci360-android-app/build.gradle.kts` |
| Native Android | Kotlin | 2.0.21 | `ci360-android-app/build.gradle.kts` |
| Native Android | Gradle wrapper | 8.10.2 | `ci360-android-app/gradle/wrapper/gradle-wrapper.properties` |
| Native Android | compileSdk / targetSdk / minSdk | 35 / 35 / 24 | `ci360-android-app/app/build.gradle.kts` |
| Native Android | Java target | 17 | `ci360-android-app/app/build.gradle.kts` |
| Native Android | CI 360 SASCollector SDK (jar) | 1.90.1 | `MainActivity.kt` (`infoScreen()` comment; read from the jar's `META-INF/MANIFEST.MF`) |
| Flutter | Dart SDK constraint | `^3.12.2` | `ci360-flutter-android-app/pubspec.yaml` (`environment.sdk`) |
| Flutter | Flutter channel | stable | `ci360-flutter-android-app/.metadata` (no pinned Flutter release number is checked in — only the tool's create revision) |
| Flutter/Android | Android Gradle Plugin | 9.0.1 | `ci360-flutter-android-app/android/settings.gradle.kts` |
| Flutter/Android | Kotlin (for the `mobile_sdk_flutter` Android bridge) | 2.3.20 | `ci360-flutter-android-app/android/settings.gradle.kts` |
| Flutter/Android | Java target | 17 | `ci360-flutter-android-app/android/app/build.gradle.kts` |
| Flutter/Android | compileSdk / minSdk / targetSdk | Flutter-managed (`flutter.compileSdkVersion` / `flutter.minSdkVersion` / `flutter.targetSdkVersion`) | `ci360-flutter-android-app/android/app/build.gradle.kts` |

Both apps target the same CI 360 tenant model (Tenant ID / App ID / Tag Server) and the same set of
SDK capabilities — the Flutter app reaches them through the vendored `mobile_sdk_flutter` plugin
rather than by depending on the SASCollector Android SDK directly.

## How the Flutter side is wired

Every SDK call in the Flutter app funnels through the same three layers before it reaches native
code, so each example below only needs to show the two layers that actually change per capability:

1. **App-level facade** — `lib/sdk.dart`'s `CI360SDK` class. This is what screens in `lib/shell.dart`
   and `lib/screens_*.dart` call.
2. **Plugin operation mapping** — `mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`'s `MobileSdkFlutter`
   class. This turns a plugin method into a canonical operation name (e.g. `sdk.page.track`) and a
   Dart `Map` of inputs, then calls `executeOperation(...)`.
3. **Method channel** (unchanged across every example) —
   `mobile_sdk_flutter/lib/mobile_sdk_flutter_method_channel.dart`:

   ```dart
   final methodChannel = const MethodChannel('mobile_sdk_flutter');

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

   On the Android side this single channel method dispatches through
   `com.ci360.mobile.core.CI360AndroidExecutor` to
   `com.ci360.mobile.core.SASCollectorCI360AndroidAdapter`, which calls the exact same
   `com.sas.mkt.mobile.sdk.SASCollector` methods the Kotlin app calls directly. The two apps are
   two different front doors onto the same native SDK.

The Content spots (interstitial/inline ad views) are the one exception — those render through real
native `PlatformView`s (`AndroidView`) rather than the `executeOperation` channel, which is called
out in [Content](#expand-content-spots) below.

## Functionality Comparisons

### Example: Initialize SDK

<details><summary>Click to expand</summary>
<a name="expand-initialize-sdk"></a>

Initializes the CI 360 SDK against a Tenant ID / App ID / Tag Server, rebuilding the SDK's
networking layer so traffic goes to the right tenant. Both apps call `shutdown()` first if the SDK
was already initialized, since `initialize()` is a no-op once `isInitialized()` is already true.

**Using the Native Android SDK:**

```kotlin
private fun applyTenantConfig(config: TenantConfig) {
    val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
    if (collector.isInitialized()) collector.shutdown()
    if (config.tenantId.isNotBlank()) collector.setTenantID(config.tenantId)
    if (config.appId.isNotBlank()) collector.setApplicationID(config.appId)
    if (config.tagServer.isNotBlank()) collector.setTagServer(mobileTagServer(config.tagServer))
    collector.initialize(applicationContext)
}
```

Called from the Home screen's "Initialize CI 360" row (`MainActivity.kt`):

```kotlin
onClick = {
    val config = tenantStore.current()
    if (config == null) {
        toast("Save a tenant config first")
    } else {
        applyTenantConfig(config)
        toast("Initialize called")
    }
},
```

**Using Flutter with Dart:**

1. `CI360SDK.initialize()` registers the runtime-host handler (the reverse channel the native side
   uses to read active tenant config, storage, etc.) and calls the canonical `sdk.initialize`
   operation (`lib/sdk.dart`):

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

2. UI usage — the Home screen's "Initialize CI 360" row (`lib/shell.dart`):

   ```dart
   onTap: () async {
     final config = state.tenantStore.current;
     if (config == null) {
       state.toast('Save a tenant config first');
       return;
     }
     final success = await CI360SDK.initialize(
       tenantId: config.tenantId,
       appId: config.appId,
       tagServer: config.tagServer.isEmpty ? '' : state.mobileTagServer(config.tagServer),
     );
     state.toast('Initialize called');
     state.log('CI 360', 'Initialize called', success ? DebugLevel.success : DebugLevel.error);
   },
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Reset Device ID

<details><summary>Click to expand</summary>
<a name="expand-reset-device-id"></a>

Resets the CI 360-generated device identifier persisted on this device.

**Using the Native Android SDK:**

```kotlin
onClick = {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().resetDeviceID()
    toast("Device ID reset")
    log("CI 360", "Device ID reset", DebugLevel.SUCCESS)
},
```

(`MainActivity.kt`, Home screen "Reset Device ID" row.)

**Using Flutter with Dart:**

1. `CI360SDK.resetDeviceId()` (`lib/sdk.dart`):

   ```dart
   static Future<void> resetDeviceId() => _sdk.resetDeviceId();
   ```

2. The plugin maps it to the canonical `sdk.device-id.reset` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> resetDeviceId() {
     return executeOperation('sdk.device-id.reset', {}).then((_) {});
   }
   ```

3. UI usage — the Home screen's "Reset Device ID" row (`lib/shell.dart`):

   ```dart
   onTap: () async {
     await CI360SDK.resetDeviceId();
     state.toast('Device ID reset');
     state.log('CI 360', 'Device ID reset', DebugLevel.success);
   },
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: New Session

<details><summary>Click to expand</summary>
<a name="expand-new-session"></a>

Restarts SDK collection (a fresh session) without changing the current visitor identity, by
reapplying the saved tenant config.

**Using the Native Android SDK:**

```kotlin
onClick = {
    val config = tenantStore.current()
    if (config == null) {
        toast("Save a tenant config first")
    } else {
        // Reapply the saved config, not just shutdown()+initialize() alone -- a bare restart
        // falls back to whatever's in assets/SASCollector.properties.
        applyTenantConfig(config)
        toast("New session started")
        log("CI 360", "New session started", DebugLevel.SUCCESS)
    }
},
```

(`MainActivity.kt`, Home screen "New Session" row — reuses the same `applyTenantConfig()` shown in
[Initialize SDK](#expand-initialize-sdk).)

**Using Flutter with Dart:**

1. `CI360SDK.newSession()` shuts the SDK down and re-initializes it (`lib/sdk.dart`):

   ```dart
   static Future<bool> newSession({required String tenantId, required String appId, required String tagServer}) async {
     await _sdk.shutdown();
     return initialize(tenantId: tenantId, appId: appId, tagServer: tagServer);
   }
   ```

2. UI usage — the Home screen's "New Session" row (`lib/shell.dart`):

   ```dart
   onTap: () async {
     final config = state.tenantStore.current;
     await CI360SDK.newSession(
       tenantId: config?.tenantId ?? '',
       appId: config?.appId ?? '',
       tagServer: config != null ? state.mobileTagServer(config.tagServer) : '',
     );
     state.toast('New session started');
     state.log('CI 360', 'New session started', DebugLevel.success);
   },
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Disable SDK

<details><summary>Click to expand</summary>
<a name="expand-disable-sdk"></a>

Turns CI 360 collection off for the current process.

**Using the Native Android SDK:**

```kotlin
onClick = {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().shutdown()
    toast("SDK shutdown called")
    log("CI 360", "SDK shutdown called", DebugLevel.SUCCESS)
},
```

(`MainActivity.kt`, Settings screen "Disable SDK" row.)

**Using Flutter with Dart:**

1. `CI360SDK.shutdown()` (`lib/sdk.dart`):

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

3. UI usage — the Settings screen's "Disable SDK" row (`lib/shell.dart`):

   ```dart
   onTap: () async {
     await CI360SDK.shutdown();
     state.toast('SDK shutdown called');
     state.log('CI 360', 'SDK shutdown called', DebugLevel.success);
   },
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Detach Identity / Detach & Re-Initialize

<details><summary>Click to expand</summary>
<a name="expand-detach-identity"></a>

Clears the CI 360 identity currently attached to this device. "Detach & Re-Initialize" is the same
operation with the SDK immediately re-initialized afterward.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, title) {
    val callback = com.sas.mkt.mobile.sdk.SASCollector.DetachIdentityCallback { success ->
        runOnUiThread {
            val message = "$title ${if (success) "succeeded" else "failed"}"
            toast(message)
            log("CI 360", message, if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
        }
    }
    val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
    if (reinitialize) collector.shutdownAndDetachIdentity(callback) else collector.detachIdentity(callback)
},
```

(`MainActivity.kt`, `detachIdentityScreen(reinitialize: Boolean)` — one function backs both the
"Detach Identity" and "Detach & Re-Initialize" Home rows.)

**Using Flutter with Dart:**

1. `CI360SDK.detachIdentity(...)` detaches, and re-initializes only if `reinitialize` is set
   (`lib/sdk.dart`):

   ```dart
   static Future<bool> detachIdentity({bool reinitialize = false, String? tenantId, String? appId, String? tagServer}) async {
     final success = await _sdk.detachIdentity();
     if (reinitialize && success) {
       await initialize(tenantId: tenantId ?? '', appId: appId ?? '', tagServer: tagServer ?? '');
     }
     return success;
   }
   ```

2. The plugin maps the detach call to the canonical `sdk.identity.detach` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<bool> detachIdentity() {
     return executeOperation('sdk.identity.detach', {})
         .then((result) => result['success'] == true);
   }
   ```

3. UI usage — one widget for both variants, parameterized by `reinitialize`
   (`lib/screens_sdk_control.dart`):

   ```dart
   class DetachIdentityScreen extends StatelessWidget {
     final bool reinitialize;
     const DetachIdentityScreen({super.key, required this.reinitialize});
     // ...
     Style.primaryButton(title, () async {
       final config = state.tenantStore.current;
       final success = await CI360SDK.detachIdentity(
         reinitialize: reinitialize,
         tenantId: config?.tenantId,
         appId: config?.appId,
         tagServer: config != null ? state.mobileTagServer(config.tagServer) : null,
       );
       final message = '$title ${success ? "succeeded" : "failed"}';
       state.toast(message);
       state.log('CI 360', message, success ? DebugLevel.success : DebugLevel.error);
     }),
   }
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Profile: Attach Identity

<details><summary>Click to expand</summary>
<a name="expand-attach-identity"></a>

Associates a known identity (an identity type/value pair, e.g. `customer_id`) with the current CI
360 visitor.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, "Identify visitor") {
    val type = typeField.text.toString().trim()
    val value = valueField.text.toString().trim()
    if (type.isBlank() || value.isBlank()) {
        toast("Identity type and value are required")
        return@primaryButton
    }
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().identity(type, value) { success, message ->
        runOnUiThread {
            val logMessage = "Identity ${if (success) "succeeded" else "failed"}: $type${message?.let { " ($it)" } ?: ""}"
            toast(logMessage)
            log("Profile", logMessage, if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
        }
    }
},
```

(`MainActivity.kt`, `profileScreen()`.)

**Using Flutter with Dart:**

1. `CI360SDK.identify(type, value)` (`lib/sdk.dart`):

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

3. UI usage — the Profile screen's "Identify visitor" button (`lib/screens_sdk_control.dart`):

   ```dart
   Style.primaryButton('Identify visitor', () async {
     final type = typeController.text.trim();
     final value = valueController.text.trim();
     if (type.isEmpty || value.isEmpty) {
       state.toast('Identity type and value are required');
       return;
     }
     final success = await CI360SDK.identify(type, value);
     final message = 'Identity ${success ? "succeeded" : "failed"}: $type';
     state.toast(message);
     state.log('Profile', message, success ? DebugLevel.success : DebugLevel.error);
   }),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Custom Event

<details><summary>Click to expand</summary>
<a name="expand-custom-event"></a>

Sends a named app event with a map of string attributes.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, "Send Event") {
    val name = eventNameField.text.toString().trim()
    val attributes = jsonToStringMap(attributesField.text.toString().ifBlank { "{}" })
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(name, attributes)
    toast("Sent event: $name")
    log("Events", "Sent event: $name", DebugLevel.SUCCESS)
},
```

(`MainActivity.kt`, `customEventScreen()`.)

**Using Flutter with Dart:**

1. `CI360SDK.addAppEvent(name, attributes)` (`lib/sdk.dart`):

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

3. UI usage — the Custom Event screen's "Send Event" button (`lib/screens_events.dart`):

   ```dart
   Style.primaryButton('Send Event', () async {
     final name = nameController.text.trim();
     if (name.isEmpty) {
       state.toast('Event name required');
       return;
     }
     final attributes = jsonToStringMap(attributesController.text);
     if (attributes == null) {
       state.toast('Invalid attributes JSON');
       return;
     }
     await CI360SDK.addAppEvent(name, attributes);
     state.toast('Sent event: $name');
     state.log('Events', 'Sent event: $name', DebugLevel.success);
   }),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Page Tracking (newPage Event)

<details><summary>Click to expand</summary>
<a name="expand-page-tracking"></a>

Tracks a page view by URI.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, "Track Page") {
    val uri = uriField.text.toString().trim().ifBlank { "/" }
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().newPage(uri)
    toast("Tracked page: $uri")
    log("Events", "Tracked page: $uri", DebugLevel.SUCCESS)
},
```

(`MainActivity.kt`, `newPageEventScreen()`.)

**Using Flutter with Dart:**

1. `CI360SDK.newPage(uri)` (`lib/sdk.dart`):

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

3. UI usage — the newPage Event screen's "Track Page" button (`lib/screens_events.dart`):

   ```dart
   Style.primaryButton('Track Page', () async {
     final uri = uriController.text.trim().isEmpty ? '/' : uriController.text.trim();
     await CI360SDK.newPage(uri);
     state.toast('Tracked page: $uri');
     state.log('Events', 'Tracked page: $uri', DebugLevel.success);
   }),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Product View / Cart Event

<details><summary>Click to expand</summary>
<a name="expand-cart-event"></a>

Sends a cart-style event — an app event carrying one or more cart line items, built with the SDK's
cart-item helper rather than a plain attribute map.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, "Send Cart Event") {
    val name = cartNameField.text.toString().trim()
    val cartItem = jsonToStringMap(cartItemField.text.toString().ifBlank { "{}" })
    val event = com.sas.mkt.mobile.sdk.SASCollectorEvent(name, LinkedHashMap())
    event.addCartItem(cartItem)
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(event)
    toast("Sent cart event: $name")
    log("Cart Event", "Sent cart event: $name", DebugLevel.SUCCESS)
},
```

(`MainActivity.kt`, `productViewCartEventScreen()` — Cart Item section.)

**Using Flutter with Dart:**

1. `CI360SDK.addCartEvent(name, attributes, cartItem)` (`lib/sdk.dart`):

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

3. UI usage — the Product View: Cart Event screen's "Send Cart Event" button
   (`lib/screens_events.dart`):

   ```dart
   Style.primaryButton('Send Cart Event', () async {
     final name = cartEventName.text.trim();
     final item = jsonToStringMap(cartItem.text);
     if (item == null || item.isEmpty) {
       state.toast('Cart item must contain at least one field');
       return;
     }
     await CI360SDK.addCartEvent(name, const {}, item);
     state.toast('Sent cart event: $name');
     state.log('Cart Event', 'Sent cart event: $name', DebugLevel.success);
   }),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Content (Interstitial, Inline, Data-Only Spots)

<details><summary>Click to expand</summary>
<a name="expand-content-spots"></a>

Loads and displays CI 360 content spots — a full-screen interstitial ad, an inline ad rendered in
the layout, and a data-only spot whose raw content the app renders itself.

**Using the Native Android SDK:**

```kotlin
// Interstitial
val ad = com.sas.mkt.mobile.sdk.ads.SASCollectorInterstitialAd(this)
ad.setDelegate(object : com.sas.ia.android.sdk.AdDelegate() {
    override fun onLoaded(loaded: com.sas.ia.android.sdk.AbstractAd) {
        (loaded as? com.sas.mkt.mobile.sdk.ads.SASCollectorInterstitialAd)?.show()
    }
})
ad.load(spotSettings.contentInterstitial, null)

// Inline
val inlineAd = com.sas.mkt.mobile.sdk.ads.SASCollectorAd(this).apply {
    setDelegate(object : com.sas.ia.android.sdk.AdDelegate() { /* onLoaded, onLoadFailed, ... */ })
}
inlineAd.load(spotSettings.contentInline, null)

// Data-only
com.sas.mkt.mobile.sdk.SASCollector.getInstance().loadSpotData(spotId, callback)
// ... in the callback's data(id, data):
com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.contentDataOnly)
```

(`MainActivity.kt`, `contentScreen()`.)

**Using Flutter with Dart:**

The interstitial and inline ads are **not** routed through `executeOperation` — they render through
real native `PlatformView`s exposed by the plugin's own widgets.

1. Interstitial and inline ad widgets (`mobile_sdk_flutter/lib/views/sas_collector_interstitial_ad_view.dart`
   and `mobile_sdk_flutter/lib/views/sas_collector_inline_ad_view.dart`) wrap an `AndroidView`/`UiKitView`
   keyed by `spotID`:

   ```dart
   return AndroidView(
     viewType: 'interstitialAdView',
     onPlatformViewCreated: onPlatformViewCreated,
     creationParams: <String, dynamic>{'spotID': widget.spotID},
     creationParamsCodec: const StandardMessageCodec(),
   );
   ```

2. UI usage of both widgets, plus the data-only spot going through `CI360SDK.loadSpotData` /
   `registerSpotViewable` (`lib/screens_content_search.dart`):

   ```dart
   SASCollectorInterstitialAdView(
     spotID: spots.contentInterstitial,
     onCreated: (controller) => _interstitialController = controller,
   ),
   // ...
   Style.primaryButton('Show Interstitial Content', () async {
     await _interstitialController?.showAd();
   }),
   // ...
   SASCollectorInlineAdView(
     spotID: spots.contentInline,
     onCreated: (_) => state.log('Content', 'Inline spot loaded', DebugLevel.success),
   ),
   // ...
   Style.primaryButton('Load Data', () async {
     final data = await CI360SDK.loadSpotData(spots.contentDataOnly);
     setState(() => _dataOnlyResponse = data.isEmpty ? 'No content for spot' : data);
     await CI360SDK.registerSpotViewable(spots.contentDataOnly);
     state.log('Content', 'registerSpotViewable() called', DebugLevel.success);
   }),
   ```

   `CI360SDK.loadSpotData`/`registerSpotViewable` themselves go through the shared operation
   contract (`lib/sdk.dart` → `mobile_sdk_flutter.dart`'s `sdk.content.load` / `sdk.spot.signal`
   operations → the same `SASCollector.loadSpotData()` / `registerSpotViewable()` calls the Kotlin
   app makes directly).

[Back to Top](#back-to-top)

</details>

---

### Example: Search (JSON and HTML Spots)

<details><summary>Click to expand</summary>
<a name="expand-search-spots"></a>

Loads a data-only spot and renders it either as pretty-printed JSON or as HTML in an embedded web
view — the same `loadSpotData`/`registerSpotViewable`/`registerSpotClicked` calls as
[Content](#expand-content-spots), applied to search result spots.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, "Load JSON Content") {
    loadSpot(spotSettings.searchJson, "Search") { content ->
        jsonResponse.text = prettyJson(content)
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.searchJson)
    }
},
// ...
Style.primaryButton(this, "Load HTML Content") {
    loadSpot(spotSettings.searchHtml, "Search") { content ->
        if (looksLikeHtml(content)) {
            web.loadDataWithBaseURL(null, content, "text/html", "UTF-8", null)
        } else {
            web.loadDataWithBaseURL(null, "<pre>${android.text.Html.escapeHtml(content)}</pre>", "text/html", "UTF-8", null)
        }
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.searchHtml)
    }
},
```

(`MainActivity.kt`, `searchScreen()`, using the shared `loadSpot()` helper built on
`SASCollector.SpotDataCallback`.)

**Using Flutter with Dart:**

1. Both variants call the same `CI360SDK.loadSpotData` shown in [Content](#expand-content-spots),
   then render the result — JSON via `prettyJson`, HTML via a `WebViewController`
   (`lib/screens_content_search.dart`):

   ```dart
   Style.primaryButton('Load JSON Content', () async {
     final data = await CI360SDK.loadSpotData(spots.searchJson);
     setState(() => _jsonResponse = prettyJson(data));
     await CI360SDK.registerSpotViewable(spots.searchJson);
     state.log('Search', 'JSON spot rendered and viewable registered', DebugLevel.success);
   }),
   // ...
   Style.primaryButton('Load HTML Content', () async {
     final data = await CI360SDK.loadSpotData(spots.searchHtml);
     final html = looksLikeHtml(data) ? data : '<pre>${data.replaceAll('&', '&amp;').replaceAll('<', '&lt;')}</pre>';
     await _webController.loadHtmlString(html);
     await CI360SDK.registerSpotViewable(spots.searchHtml);
     state.log('Search', 'HTML spot rendered and viewable registered', DebugLevel.success);
   }),
   ```

2. `_webController` is a `package:webview_flutter` `WebViewController`, created once in `initState`:

   ```dart
   _webController = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted);
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Diagnostics (SDK Values Retrieval)

<details><summary>Click to expand</summary>
<a name="expand-diagnostics"></a>

Reads back live SDK state: application version, tenant ID, tag server, device ID, CI 360 ID,
session ID, and load ID.

**Using the Native Android SDK:**

```kotlin
val collector = com.sas.mkt.mobile.sdk.SASCollector.getInstance()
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
```

(`MainActivity.kt`, `diagnosticsScreen()` — `sdkValue { }` guards every getter, since several
SASCollector getters throw if `initialize()` was never called this session.)

**Using Flutter with Dart:**

1. Each diagnostics getter in `lib/sdk.dart` funnels through the same `value()` guard, mirroring
   `sdkValue { }` above:

   ```dart
   static Future<String> value(Future<String?> Function() fetch, {String fallback = '-'}) async {
     if (!isInitialized) return fallback;
     try {
       return (await fetch()) ?? fallback;
     } catch (_) {
       return fallback;
     }
   }

   static Future<String?> deviceId() => _sdk.getDeviceId();
   static Future<String?> tenantId() => _sdk.getTenantId();
   static Future<String?> tagServer() => _sdk.getTagServer();
   static Future<String?> applicationVersion() => _sdk.getApplicationVersion();
   static Future<String?> ci360Id() => _sdk.getCi360Id();
   static Future<String?> sessionId() => _sdk.getSessionId();
   static Future<String?> loadId() => _sdk.getLoadId();
   ```

2. Each of those plugin getters reads from one shared `sdk.diagnostics.read` operation
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<String> getDeviceId() => _diagnosticString('deviceId');

   Future<String> _diagnosticString(String key) => executeOperation(
         'sdk.diagnostics.read',
         const <String, dynamic>{},
       ).then((result) => result[key]?.toString() ?? '');
   ```

3. UI usage — the Diagnostics screen's refresh routine (`lib/screens_features.dart`):

   ```dart
   Future<void> _refresh() async {
     final v = <String, String>{};
     if (CI360SDK.isInitialized) {
       v['App Version'] = await CI360SDK.value(CI360SDK.applicationVersion);
       v['Tenant ID'] = await CI360SDK.value(CI360SDK.tenantId);
       v['Tag Server'] = await CI360SDK.value(CI360SDK.tagServer);
       v['Device ID'] = await CI360SDK.value(CI360SDK.deviceId);
       v['CI 360 ID'] = await CI360SDK.value(CI360SDK.ci360Id);
       v['Session ID'] = await CI360SDK.value(CI360SDK.sessionId);
       v['Load ID'] = await CI360SDK.value(CI360SDK.loadId);
     }
     // ...
   }
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Location & Geofence Monitoring

<details><summary>Click to expand</summary>
<a name="expand-location"></a>

Starts or stops CI 360 location and geofence monitoring, gated on runtime location permission.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, "Start monitoring") {
    val fineGranted = androidx.core.content.ContextCompat.checkSelfPermission(
        this, android.Manifest.permission.ACCESS_FINE_LOCATION,
    ) == android.content.pm.PackageManager.PERMISSION_GRANTED
    if (!fineGranted) {
        locationPermissionLauncher.launch(
            arrayOf(android.Manifest.permission.ACCESS_FINE_LOCATION, android.Manifest.permission.ACCESS_COARSE_LOCATION),
        )
        return@primaryButton
    }
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().startMonitoringLocation()
},
Style.dangerButton(this, "Stop monitoring") {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().disableLocationMonitoring()
},
```

(`MainActivity.kt`, `locationScreen()`.)

**Using Flutter with Dart:**

1. `CI360SDK.startMonitoringLocation()` / `disableLocationMonitoring()` (`lib/sdk.dart`):

   ```dart
   static Future<void> startMonitoringLocation() => _sdk.startMonitoringLocation();
   static Future<void> disableLocationMonitoring() => _sdk.disableLocationMonitoring();
   ```

2. The plugin maps both to the canonical `sdk.location.monitor` operation, toggled by `enabled`
   (`mobile_sdk_flutter/lib/mobile_sdk_flutter.dart`):

   ```dart
   Future<void> startMonitoringLocation() async {
     return executeOperation('sdk.location.monitor', {'enabled': true}).then((_) {});
   }

   Future<void> disableLocationMonitoring() {
     return executeOperation('sdk.location.monitor', {'enabled': false}).then((_) {});
   }
   ```

3. UI usage, gated on `package:permission_handler` instead of Android's own permission APIs
   (`lib/screens_features.dart`):

   ```dart
   Style.primaryButton('Start monitoring', () async {
     final status = await Permission.locationWhenInUse.status;
     if (!status.isGranted) {
       await Permission.locationWhenInUse.request();
       state.toast('Location permission requested');
       return;
     }
     await CI360SDK.startMonitoringLocation();
     state.toast('Requested location monitoring');
   }),
   Style.dangerButton('Stop monitoring', () async {
     await CI360SDK.disableLocationMonitoring();
     state.toast('Stopped location monitoring');
   }),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Notifications (Message Registration)

<details><summary>Click to expand</summary>
<a name="expand-notifications"></a>

Registers a push-message device token with CI 360 so in-app and push messages can be delivered to
this device.

**Using the Native Android SDK:**

```kotlin
Style.primaryButton(this, "Register token") {
    val token = tokenField.text.toString().trim()
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerForMobileMessages(token) { success ->
        runOnUiThread {
            toast(if (success) "Token registered" else "Token registration failed")
            log("Notifications", if (success) "Token registered" else "Token registration failed", if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
        }
    }
},
```

(`MainActivity.kt`, `notificationsScreen()` — an FCM token is registered/unregistered here; the app
also sets a `SASMobileMessagingDelegate2` at startup in `configureMobileMessaging()` to receive
in-app/push callbacks into its message inbox.)

**Using Flutter with Dart:**

1. `CI360SDK.registerForMobileMessages(token)` (`lib/sdk.dart`):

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

3. UI usage — the Notifications screen's "Register token" button (`lib/screens_features.dart`):

   ```dart
   Style.primaryButton('Register token', () async {
     final token = tokenController.text.trim();
     if (token.isEmpty) {
       state.toast('Device token required');
       return;
     }
     await CI360SDK.registerForMobileMessages(token);
     state.toast('Token registered');
     state.log('Notifications', 'Token registered', DebugLevel.success);
   }),
   ```

The in-app/push message inbox itself (`state.messageInbox`, `lib/stores.dart`'s
`MessageInboxStore`) is populated the same way as the native app's `MessageInboxStore` — entries
are inserted as messaging callbacks arrive, and the Notifications screen renders whatever's in it.

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Visitor Events API

<details><summary>Click to expand</summary>
<a name="expand-server-visitor-events"></a>

Sends a visitor "load" event straight to the CI 360 server-side REST gateway over plain HTTP(S),
independent of the on-device SDK — useful for testing the gateway itself or for server-driven event
sends.

**Using the Native Android SDK:**

```kotlin
fun loadEvent(uri: String, appId: String): String {
    val event = JSONObject()
    event.put("eventName", "load")
    event.put("channel", "mobile")
    event.put("uri", uri.trim())
    event.put("clientTime", Instant.now().toString())
    event.put("mobile", JSONObject().put("appId", appId.trim()))
    return event.toString()
}

fun sendVisitorEvent(config: ServerConfig, visitorId: String, uri: String, appId: String): ServerResponse =
    request(
        "POST",
        ServerSideContract.visitorEventsUrl(config, visitorId),
        config,
        ServerSideContract.loadEvent(uri, appId),
        "application/x-ndjson",
    )
```

(`ServerSide.kt` — plain `HttpURLConnection`, no OkHttp/Retrofit; called from `serverEventsScreen()`'s
"Send Visitor Event" button.)

**Using Flutter with Dart:**

1. The same URL/body shaping and a plain `package:http` client, mirroring `ServerSide.kt`
   (`lib/server_side.dart`):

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

2. UI usage — the Server-Side APIs screen's "Send Visitor Event" button (`lib/screens_server.dart`):

   ```dart
   Style.primaryButton('Send Visitor Event', () async {
     final config = ServerConfig(host.text, tenantId.text, token.text);
     final error = ServerSideContract.validate(config);
     if (error != null) {
       state.toast(error);
       return;
     }
     final result = await state.serverSideClient
         .sendVisitorEvent(config, visitorId.text.trim(), uri.text.trim().isEmpty ? '/' : uri.text.trim(), appId);
     setState(() => response = 'HTTP ${result.status}\n${result.body}');
     state.log('Server-Side APIs', 'Visitor event succeeded: HTTP ${result.status}', DebugLevel.success);
   }),
   ```

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Content API

<details><summary>Click to expand</summary>
<a name="expand-server-content"></a>

Fetches personalized spot content directly from the server-side gateway by identity type/value,
rather than from the on-device SDK.

**Using the Native Android SDK:**

```kotlin
fun contentUrl(config: ServerConfig, idType: String, idValue: String, spotKey: String) =
    "${gateway(config.gatewayHost)}/t/content/${segment(config.externalTenantId)}/id_type=${segment(idType)}/id_value=${segment(idValue)}/spotkey=${segment(spotKey)}"

fun fetchContent(config: ServerConfig, idType: String, idValue: String, spotKey: String): ServerResponse =
    request("GET", ServerSideContract.contentUrl(config, idType, idValue, spotKey), config)
```

(`ServerSide.kt`; called from `serverContentScreen()`'s "Fetch Content" button.)

**Using Flutter with Dart:**

1. The same URL shaping and GET request (`lib/server_side.dart`):

   ```dart
   static String contentUrl(ServerConfig config, String idType, String idValue, String spotKey) =>
       '${_gateway(config.gatewayHost)}/t/content/${Uri.encodeComponent(config.externalTenantId.trim())}/id_type=${Uri.encodeComponent(idType)}/id_value=${Uri.encodeComponent(idValue)}/spotkey=${Uri.encodeComponent(spotKey)}';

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

2. UI usage — the Server-Side Content screen's "Fetch Content" button (`lib/screens_server.dart`):

   ```dart
   Style.primaryButton('Fetch Content', () async {
     final config = ServerConfig(host.text, tenantId.text, token.text);
     final error = ServerSideContract.validate(config);
     final idValue = identityValue.text.trim();
     if (error != null || idValue.isEmpty) {
       state.toast(error ?? 'Identity Value is required');
       return;
     }
     final result = await state.serverSideClient.fetchContent(config, identityType.text, idValue, spots.serverSideContent);
     setState(() => response = 'HTTP ${result.status}\n${result.body}');
     state.log('Server-Side Content', 'Fetch succeeded: HTTP ${result.status}', DebugLevel.success);
   }),
   ```

[Back to Top](#back-to-top)

</details>
