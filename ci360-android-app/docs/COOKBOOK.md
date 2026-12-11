# CI 360 Mobile SDK — API Cookbook (Native Android)

Working with the Native Android (Kotlin) CI360 Mobile SDK. This cookbook walks through every
capability exercised by this sample app — SDK lifecycle, identity, events, content, search,
diagnostics, location, notifications, and the server-side gateway APIs — showing the real Kotlin
call site for each one, feature by feature. Unlike the hybrid (Flutter / React Native) apps'
cookbooks in this monorepo, there's no second framework to compare against here: this app calls
the vendored `SASCollector.jar` directly, so each example below is a standalone SDK usage
reference rather than a side-by-side comparison. Every snippet is copied or adapted directly from
`app/src/main/java/com/example/ci360simple/MainActivity.kt` (and its small supporting files) in
this repo — nothing here is a hypothetical API.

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
14. [Notifications (Device Token Registration)](#expand-notifications)
15. [Server-Side Visitor Events API](#expand-server-visitor-events)
16. [Server-Side Content API](#expand-server-content)

## Framework Versions

| Component | Version | Source |
|---|---|---|
| Android Gradle Plugin | `8.6.1` | `build.gradle.kts` |
| Kotlin | `2.0.21` | `build.gradle.kts` |
| Gradle wrapper | `8.10.2` | `gradle/wrapper/gradle-wrapper.properties` |
| compileSdk / targetSdk | `35` | `app/build.gradle.kts` |
| minSdk | `24` | `app/build.gradle.kts` |
| JDK / Kotlin toolchain | `17` | `app/build.gradle.kts` (`jvmToolchain(17)`) |
| CI 360 SASCollector SDK (jar) | `1.90.1` | `app/libs/SASCollector.jar`, confirmed via the jar's own `META-INF/MANIFEST.MF` (`Implementation-Version`); noted in a comment in `MainActivity.kt`'s `infoScreen()`, since the SDK exposes no runtime `getSDKVersion()` call and Android's dex packaging drops the jar's manifest at build time |
| Key libraries | `androidx.core:core-ktx:1.15.0`, `androidx.appcompat:appcompat:1.7.0`, `com.google.android.material:material:1.12.0`, `com.google.code.gson:gson:2.8.9` (required on the classpath at runtime by `SASCollector.jar`, which does not bundle its own GSON) | `app/build.gradle.kts` |

## SDK Usage Reference

### Example: Initialize SDK

<details><summary>Click to expand</summary>
<a name="expand-initialize-sdk"></a>

Initializes the CI 360 SDK against a Tenant ID, App ID, and Tag Server, which builds (or rebuilds)
the SDK's internal networking layer so collected traffic is sent to the right tenant. If the SDK
is already initialized, `initialize()` is a no-op — this app calls `shutdown()` first whenever a
config might have changed, so the setters below actually take effect before initializing again.

**Kotlin:**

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

Called from the Home screen's "Initialize CI 360" row:

```kotlin
onClick = {
    val config = tenantStore.current()
    if (config == null) {
        toast("Save a tenant config first")
        log("CI 360", "Save a tenant config first", DebugLevel.WARNING)
    } else {
        try {
            applyTenantConfig(config)
            toast("Initialize called")
            log("CI 360", "Initialize called", DebugLevel.SUCCESS)
        } catch (error: Throwable) {
            toast("Initialize failed: ${error}")
            log("CI 360", "Initialize failed: $error", DebugLevel.ERROR)
        }
    }
},
```

Wired to the Home screen's SDK Control section in `MainActivity.kt` (`homeScreen()` /
`applyTenantConfig()`). The same `applyTenantConfig()` is reused by [New Session](#expand-new-session)
and by the App Configuration screen's Save button.

[Back to Top](#back-to-top)

</details>

---

### Example: Reset Device ID

<details><summary>Click to expand</summary>
<a name="expand-reset-device-id"></a>

Resets the CI 360-generated device identifier that's persisted on this device. Useful for
simulating a "new device" during testing without reinstalling the app.

**Kotlin:**

```kotlin
onClick = {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().resetDeviceID()
    toast("Device ID reset")
    log("CI 360", "Device ID reset", DebugLevel.SUCCESS)
},
```

Wired to the Home screen's SDK Control section in `MainActivity.kt` ("Reset Device ID" row inside
`homeScreen()`).

[Back to Top](#back-to-top)

</details>

---

### Example: New Session

<details><summary>Click to expand</summary>
<a name="expand-new-session"></a>

Restarts SDK collection — a fresh session — without changing the current visitor's identity, by
reapplying the saved tenant config through the same `applyTenantConfig()` helper used for
Initialize. A bare `shutdown()` + `initialize()` alone isn't enough on its own if any config setter
values need to be re-asserted first.

**Kotlin:**

```kotlin
onClick = {
    val config = tenantStore.current()
    if (config == null) {
        toast("Save a tenant config first")
        log("CI 360", "Save a tenant config first", DebugLevel.WARNING)
    } else {
        // Reapply the saved config, not just shutdown()+initialize() alone --
        // a bare restart falls back to whatever's in assets/SASCollector.properties.
        applyTenantConfig(config)
        toast("New session started")
        log("CI 360", "New session started", DebugLevel.SUCCESS)
    }
},
```

Wired to the Home screen's SDK Control section in `MainActivity.kt` ("New Session" row inside
`homeScreen()`), reusing the `applyTenantConfig()` shown under
[Initialize SDK](#expand-initialize-sdk).

[Back to Top](#back-to-top)

</details>

---

### Example: Disable SDK

<details><summary>Click to expand</summary>
<a name="expand-disable-sdk"></a>

Shuts the SDK down, stopping further collection until it's initialized again. This is also the
required first step before re-initializing against a different tenant, since `initialize()` is a
no-op once the SDK considers itself already initialized.

**Kotlin:**

```kotlin
onClick = {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().shutdown()
    toast("SDK shutdown called")
    log("CI 360", "SDK shutdown called", DebugLevel.SUCCESS)
},
```

Wired to the Settings screen's SDK Control section in `MainActivity.kt` ("Disable SDK" row inside
`settingsScreen()`).

[Back to Top](#back-to-top)

</details>

---

### Example: Detach Identity / Detach & Re-Initialize

<details><summary>Click to expand</summary>
<a name="expand-detach-identity"></a>

Clears the CI 360 identity currently attached to this device (see
[Profile: Attach Identity](#expand-attach-identity)) — after a detach, the device reverts to being
anonymous again. The app exposes two Home-screen entry points that share one implementation:
**Detach Identity** (`detachIdentity()`) and **Detach & Re-Initialize**
(`shutdownAndDetachIdentity()`, which also shuts the SDK down as part of the same call), both
driven by one `reinitialize` flag.

**Kotlin:**

```kotlin
private fun detachIdentityScreen(reinitialize: Boolean): View {
    val title = if (reinitialize) "Detach & Re-Initialize" else "Detach Identity"
    ...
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
}
```

Wired to the Home screen's SDK Control section in `MainActivity.kt` — the "Detach Identity" and
"Detach & Re-Initialize" rows both push `detachIdentityScreen(reinitialize = …)`.

[Back to Top](#back-to-top)

</details>

---

### Example: Profile: Attach Identity

<details><summary>Click to expand</summary>
<a name="expand-attach-identity"></a>

Associates a known identity (a type/value pair, e.g. a customer ID) with the current CI 360
visitor, so subsequent activity on this device is tied to that identity rather than an anonymous
device ID. The completion callback reports both a success flag and an optional message.

**Kotlin:**

```kotlin
val (typeRow, typeField) = Style.fieldRow(this, "Identity type", com.sas.mkt.mobile.sdk.SASCollector.IDENTITY_TYPE_CUSTOMER_ID)
val (valueRow, valueField) = Style.fieldRow(this, "Identity value", "")
...
Style.primaryButton(this, "Identify visitor") {
    val type = typeField.text.toString().trim()
    val value = valueField.text.toString().trim()
    if (type.isBlank() || value.isBlank()) {
        toast("Identity type and value are required")
        log("Profile", "Identity type and value are required", DebugLevel.ERROR)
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

Wired to the Home screen's Features section → Profile row → `profileScreen()` in
`MainActivity.kt`. The same screen also reads back `collector.getDeviceID()` and
`collector.getCi360Id()` to show the current identifiers.

[Back to Top](#back-to-top)

</details>

---

### Example: Custom Event

<details><summary>Click to expand</summary>
<a name="expand-custom-event"></a>

Sends a named app event with an arbitrary set of string-valued attributes — the general-purpose
way to record app activity that doesn't fit one of the SDK's more specific event helpers (page
views, cart items, etc.).

**Kotlin:**

```kotlin
Style.primaryButton(this, "Send Event") {
    val name = eventNameField.text.toString().trim()
    if (name.isEmpty()) {
        toast("Event name required")
        log("Events", "Event name required", DebugLevel.ERROR)
        return@primaryButton
    }
    val attributes = try {
        jsonToStringMap(attributesField.text.toString().ifBlank { "{}" })
    } catch (error: Exception) {
        toast("Invalid attributes JSON: ${error.message}")
        log("Events", "Invalid attributes JSON: ${error.message}", DebugLevel.ERROR)
        return@primaryButton
    }
    try {
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(name, attributes)
        toast("Sent event: $name")
        log("Events", "Sent event: $name", DebugLevel.SUCCESS)
    } catch (error: Throwable) {
        toast("Send event failed: $error")
        log("Events", "Send event failed: $error", DebugLevel.ERROR)
    }
},
```

Wired to the Home screen's Features → Events hub → `customEventScreen()` in `MainActivity.kt`.

[Back to Top](#back-to-top)

</details>

---

### Example: Page Tracking (newPage Event)

<details><summary>Click to expand</summary>
<a name="expand-page-tracking"></a>

Tracks a page/screen view by URI, the mobile equivalent of a web page-view tag call — this is how
the SDK attributes on-device navigation to a location in the visitor's journey.

**Kotlin:**

```kotlin
Style.primaryButton(this, "Track Page") {
    val uri = uriField.text.toString().trim().ifBlank { "/" }
    try {
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().newPage(uri)
        toast("Tracked page: $uri")
        log("Events", "Tracked page: $uri", DebugLevel.SUCCESS)
    } catch (error: Throwable) {
        toast("Track page failed: $error")
        log("Events", "Track page failed: $error", DebugLevel.ERROR)
    }
},
```

Wired to the Home screen's Features → Events hub → `newPageEventScreen()` in `MainActivity.kt`.

[Back to Top](#back-to-top)

</details>

---

### Example: Product View / Cart Event

<details><summary>Click to expand</summary>
<a name="expand-cart-event"></a>

Covers two related but distinct calls on one screen: a **Product View** event, sent as a plain
`addAppEvent()` the same way as a Custom Event, and a **Cart Event**, built from a dedicated
`SASCollectorEvent` with `addCartItem()` so the SDK can recognize and structure the cart-item
payload (product ID, name, unit price, quantity) rather than treating it as opaque attributes.

**Kotlin:**

```kotlin
// Product View -- plain addAppEvent()
Style.primaryButton(this, "Send Product View Event") {
    val name = nameField.text.toString().trim()
    ...
    val attributes = jsonToStringMap(attrField.text.toString().ifBlank { "{}" })
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(name, attributes)
    toast("Sent product view event: $name")
    log("Product View", "Sent product view event: $name", DebugLevel.SUCCESS)
},

// Cart Event -- SASCollectorEvent + addCartItem()
Style.primaryButton(this, "Send Cart Event") {
    val name = cartNameField.text.toString().trim()
    ...
    val cartItem = jsonToStringMap(cartItemField.text.toString().ifBlank { "{}" })
    if (cartItem.isEmpty()) {
        toast("Cart item must contain at least one field")
        log("Cart Event", "Cart item must contain at least one field", DebugLevel.ERROR)
        return@primaryButton
    }
    val event = com.sas.mkt.mobile.sdk.SASCollectorEvent(name, LinkedHashMap())
    event.addCartItem(cartItem)
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().addAppEvent(event)
    toast("Sent cart event: $name")
    log("Cart Event", "Sent cart event: $name", DebugLevel.SUCCESS)
},
```

Wired to the Home screen's Features → Events hub → `productViewCartEventScreen()` in
`MainActivity.kt`.

[Back to Top](#back-to-top)

</details>

---

### Example: Content (Interstitial, Inline, Data-Only Spots)

<details><summary>Click to expand</summary>
<a name="expand-content-spots"></a>

Loads personalized content from a CI 360 "spot" in three shapes: a full-screen **interstitial ad**
(`SASCollectorInterstitialAd`, loaded then explicitly `show()`n once loaded), an **inline ad**
embedded directly in the screen's view hierarchy (`SASCollectorAd`), and a **data-only spot**
fetched as a raw string payload via the lower-level `loadSpotData()` API (used when the response
is arbitrary data rather than a renderable ad). Each of the three has its own delegate/callback for
load success, load failure, and (for data-only) explicit `registerSpotViewable()` /
`registerSpotClicked()` calls to record impression and click activity.

**Kotlin:**

```kotlin
// Interstitial
Style.primaryButton(this, "Show Interstitial Content") {
    val ad = com.sas.mkt.mobile.sdk.ads.SASCollectorInterstitialAd(this)
    interstitialAd = ad
    ad.setDelegate(object : com.sas.ia.android.sdk.AdDelegate() {
        override fun onLoaded(loaded: com.sas.ia.android.sdk.AbstractAd) {
            log("Content", "Interstitial loaded", DebugLevel.SUCCESS)
            (loaded as? com.sas.mkt.mobile.sdk.ads.SASCollectorInterstitialAd)?.show()
        }
        override fun onLoadFailed(loaded: com.sas.ia.android.sdk.AbstractAd, code: Int, message: String, detail: String) {
            log("Content", "Interstitial failed: $code $message $detail", DebugLevel.ERROR)
        }
        override fun onClosed(closed: com.sas.ia.android.sdk.AbstractAd) {
            log("Content", "Interstitial closed")
            interstitialAd = null
        }
    })
    ad.load(spotSettings.contentInterstitial, null)
},

// Inline
val inlineAd = com.sas.mkt.mobile.sdk.ads.SASCollectorAd(this).apply {
    setDelegate(object : com.sas.ia.android.sdk.AdDelegate() {
        override fun onLoaded(loaded: com.sas.ia.android.sdk.AbstractAd) {
            log("Content", "Inline spot loaded", DebugLevel.SUCCESS)
        }
        override fun willBeginAction(ad: com.sas.ia.android.sdk.AbstractAd, url: String): Boolean {
            log("Content", "Inline action: $url", DebugLevel.SUCCESS)
            return true
        }
    })
}
inlineAd.load(spotSettings.contentInline, null)

// Data-only
Style.primaryButton(this, "Load Data") {
    loadSpot(spotSettings.contentDataOnly, "Content") { data ->
        response.text = data
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.contentDataOnly)
        log("Content", "registerSpotViewable() called", DebugLevel.SUCCESS)
    }
},
Style.dangerButton(this, "Register Click") {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.contentDataOnly)
    toast("Click registered")
},
```

Wired to the Home screen's Features → Content row → `contentScreen()` in `MainActivity.kt`. The
three Spot IDs it loads (`contentInterstitial`, `contentInline`, `contentDataOnly`) are editable on
the Spot Definitions screen and persisted by `SpotSettingsStore`.

[Back to Top](#back-to-top)

</details>

---

### Example: Search (JSON and HTML Spots)

<details><summary>Click to expand</summary>
<a name="expand-search-spots"></a>

Loads a spot's raw content and renders it as either JSON (pretty-printed for display) or HTML
(rendered in a `WebView`), both going through the same underlying `loadSpotData()` call as the
Content screen's data-only spot, and both registering viewable/clicked activity against the spot.

**Kotlin:**

```kotlin
Style.primaryButton(this, "Load JSON Content") {
    loadSpot(spotSettings.searchJson, "Search") { content ->
        jsonResponse.text = prettyJson(content)
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.searchJson)
        log("Search", "JSON spot rendered and viewable registered", DebugLevel.SUCCESS)
    }
},
Style.dangerButton(this, "Register JSON Click") {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.searchJson)
    toast("Click registered")
},

Style.primaryButton(this, "Load HTML Content") {
    loadSpot(spotSettings.searchHtml, "Search") { content ->
        if (looksLikeHtml(content)) {
            web.loadDataWithBaseURL(null, content, "text/html", "UTF-8", null)
        } else {
            web.loadDataWithBaseURL(null, "<pre>${android.text.Html.escapeHtml(content)}</pre>", "text/html", "UTF-8", null)
        }
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotViewable(spotSettings.searchHtml)
        log("Search", "HTML spot rendered and viewable registered", DebugLevel.SUCCESS)
    }
},

// Shared loader used by both Content's data-only spot and Search
private fun loadSpot(spotId: String, source: String, render: (String) -> Unit) {
    val callback = object : com.sas.mkt.mobile.sdk.SASCollector.SpotDataCallback {
        override fun data(id: String, data: String) { render(data) }
        override fun noData(id: String) { log(source, "No content for spot", DebugLevel.WARNING) }
        override fun failure(id: String, code: Int, message: String) { log(source, "Spot load failed: $code $message", DebugLevel.ERROR) }
    }
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().loadSpotData(spotId, callback)
}
```

Wired to the Home screen's Features → Search row → `searchScreen()` in `MainActivity.kt`, sharing
the private `loadSpot()` helper also used by [Content](#expand-content-spots)'s data-only spot.

[Back to Top](#back-to-top)

</details>

---

### Example: Diagnostics (SDK Values Retrieval)

<details><summary>Click to expand</summary>
<a name="expand-diagnostics"></a>

Surfaces live SDK state — application version, tenant ID, tag server, device ID, CI 360 ID,
session ID, and load ID — read directly from the SDK's getters. Several of these getters throw if
`initialize()` hasn't been called yet this session, so the screen guards every read behind
`isInitialized()` first.

**Kotlin:**

```kotlin
private fun isSdkInitialized(): Boolean =
    try {
        com.sas.mkt.mobile.sdk.SASCollector.getInstance().isInitialized()
    } catch (error: Throwable) {
        false
    }

private fun sdkValue(fallback: String = "-", fetch: () -> String?): String =
    if (isSdkInitialized()) {
        try { fetch() ?: fallback } catch (error: Throwable) { fallback }
    } else {
        fallback
    }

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

Wired to the Home screen's Features → Diagnostics row → `diagnosticsScreen()` in
`MainActivity.kt`. The same screen also lists the app's current runtime location permission status
alongside these SDK values.

[Back to Top](#back-to-top)

</details>

---

### Example: Location & Geofence Monitoring

<details><summary>Click to expand</summary>
<a name="expand-location"></a>

Starts or stops the SDK's own location and geofence monitoring, which the SDK uses to detect
geofence entry/exit events for the current device. Android's runtime fine/coarse location
permission is requested first if not already granted, since `startMonitoringLocation()` needs it
to function.

**Kotlin:**

```kotlin
Style.primaryButton(this, "Start monitoring") {
    val fineGranted = androidx.core.content.ContextCompat.checkSelfPermission(
        this,
        android.Manifest.permission.ACCESS_FINE_LOCATION,
    ) == android.content.pm.PackageManager.PERMISSION_GRANTED
    if (!fineGranted) {
        locationPermissionLauncher.launch(
            arrayOf(android.Manifest.permission.ACCESS_FINE_LOCATION, android.Manifest.permission.ACCESS_COARSE_LOCATION),
        )
        toast("Location permission requested")
        log("Location", "Location permission requested", DebugLevel.WARNING)
        return@primaryButton
    }
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().startMonitoringLocation()
    toast("Requested location monitoring")
    log("Location", "Requested location monitoring", DebugLevel.SUCCESS)
},
Style.dangerButton(this, "Stop monitoring") {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().disableLocationMonitoring()
    toast("Stopped location monitoring")
    log("Location", "Stopped location monitoring", DebugLevel.SUCCESS)
},
```

Wired to the Home screen's Features → Location & Geofence row → `locationScreen()` in
`MainActivity.kt`.

[Back to Top](#back-to-top)

</details>

---

### Example: Notifications (Device Token Registration)

<details><summary>Click to expand</summary>
<a name="expand-notifications"></a>

Registers (or unregisters) a push messaging token — e.g. an FCM token — with CI 360, so the tenant
can target this device with push notifications. Separately, `onCreate` sets up the SDK's in-app /
push message delegate (`setMobileMessagingDelegate2`) once at startup, feeding a small in-memory
inbox that the Notifications screen also displays; this example focuses on the registration calls
themselves.

**Kotlin:**

```kotlin
Style.primaryButton(this, "Register token") {
    val token = tokenField.text.toString().trim()
    if (token.isBlank()) {
        toast("FCM token required")
        log("Notifications", "FCM token required", DebugLevel.ERROR)
        return@primaryButton
    }
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerForMobileMessages(token) { success ->
        runOnUiThread {
            toast(if (success) "Token registered" else "Token registration failed")
            log("Notifications", if (success) "Token registered" else "Token registration failed", if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
        }
    }
},
Style.dangerButton(this, "Unregister token") {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().unregisterForMobileMessages { success ->
        runOnUiThread {
            toast(if (success) "Token unregistered" else "Token unregistration failed")
            log("Notifications", if (success) "Token unregistered" else "Token unregistration failed", if (success) DebugLevel.SUCCESS else DebugLevel.ERROR)
        }
    }
},
```

Wired to the Home screen's Features → Notifications row → `notificationsScreen()` in
`MainActivity.kt`. `configureMobileMessaging()` (called once from `onCreate` when the
`"notifications"` module is enabled) sets up the notification channel, requests
`POST_NOTIFICATIONS` on Android 13+, and installs the `SASMobileMessagingDelegate2` that feeds
`MessageInboxStore`.

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Visitor Events API

<details><summary>Click to expand</summary>
<a name="expand-server-visitor-events"></a>

Sends a visitor "load" event through CI 360's server-side REST gateway instead of the on-device
SDK — useful when an event needs to originate from a server context, or to verify what the gateway
accepts independently of the mobile SDK's own networking layer. The request is a plain
`HttpURLConnection` POST with a bearer token, built from the same Tenant ID / App ID / Tag Server
config used to initialize the on-device SDK.

**Kotlin:**

```kotlin
fun visitorEventsUrl(config: ServerConfig, visitorId: String) =
    "${gateway(config.gatewayHost)}/t/events/e/${segment(config.externalTenantId)}/${segment(visitorId)}"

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

Called from the Server-Side APIs screen's "Send Visitor Event" button, on a background thread:

```kotlin
Style.primaryButton(this, "Send Visitor Event") {
    val config = ServerConfig(hostField.text.toString(), tenantIdField.text.toString(), tokenField.text.toString())
    ...
    Thread {
        val response = serverSideClient.sendVisitorEvent(config, visitorId, uriField.text.toString().ifBlank { "/" }, appId)
        runOnUiThread {
            responseView.text = "HTTP ${response.status}\n${response.body}"
            log("Server-Side APIs", "Visitor event succeeded: HTTP ${response.status}", DebugLevel.SUCCESS)
        }
    }.start()
},
```

Wired to the Home screen's Features → Server-Side APIs row → `serverEventsScreen()` in
`MainActivity.kt`, with the URL/body building in `ServerSide.kt`'s `ServerSideContract` and the HTTP
call in `ServerSideClient`.

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Content API

<details><summary>Click to expand</summary>
<a name="expand-server-content"></a>

Fetches a spot's content through the same server-side gateway rather than the on-device SDK's
`loadSpotData()` — a GET request keyed by an identity type/value pair (e.g. `_ci360_id` and the
current CI 360 ID) and the spot key, again authenticated with a bearer token.

**Kotlin:**

```kotlin
fun contentUrl(config: ServerConfig, idType: String, idValue: String, spotKey: String) =
    "${gateway(config.gatewayHost)}/t/content/${segment(config.externalTenantId)}/id_type=${segment(idType)}/id_value=${segment(idValue)}/spotkey=${segment(spotKey)}"

fun fetchContent(config: ServerConfig, idType: String, idValue: String, spotKey: String): ServerResponse =
    request("GET", ServerSideContract.contentUrl(config, idType, idValue, spotKey), config)
```

Called from the Server-Side Content screen's "Fetch Content" button, on a background thread:

```kotlin
val (idTypeRow, idTypeField) = Style.fieldRow(this, "Identity Type", "_ci360_id")
val (idValueRow, idValueField) = Style.fieldRow(this, "Identity Value", sdkValue("") { com.sas.mkt.mobile.sdk.SASCollector.getInstance().getCi360Id() })
...
Style.primaryButton(this, "Fetch Content") {
    val config = ServerConfig(hostField.text.toString(), tenantIdField.text.toString(), tokenField.text.toString())
    ...
    Thread {
        val response = serverSideClient.fetchContent(config, idTypeField.text.toString(), idValue, spotSettings.serverSideContent)
        runOnUiThread {
            responseView.text = "HTTP ${response.status}\n${response.body}"
            log("Server-Side Content", "Fetch succeeded: HTTP ${response.status}", DebugLevel.SUCCESS)
        }
    }.start()
},
Style.dangerButton(this, "Register Click") {
    com.sas.mkt.mobile.sdk.SASCollector.getInstance().registerSpotClicked(spotSettings.serverSideContent)
    toast("Click registered")
},
```

Wired to the Home screen's Features → Server-Side Content row → `serverContentScreen()` in
`MainActivity.kt`, with the URL building in `ServerSide.kt`'s `ServerSideContract` and the HTTP call
in `ServerSideClient`. Note the "Register Click" button on this screen still calls the on-device
SDK's `registerSpotClicked()` — the server-side API here is fetch-only, click/viewable registration
has no server-side equivalent in this app.

[Back to Top](#back-to-top)

</details>

---

All 16 reference capabilities are present in this app's code — none were skipped.
