Working with the Native iOS (Swift) CI360 Mobile SDK means calling `SASCollector` directly from
Swift, through a thin façade (`Sources/SDK.swift`) that every screen in this app goes through. This
app has no second framework to compare against — it *is* the reference implementation the other
sample apps in this monorepo (Android, Flutter, React Native) are ported from and compared to. So
instead of a side-by-side comparison, this is a standalone SDK usage reference: for every capability
this app exercises, it shows the real Swift call site plus the real screen that invokes it, with an
explanation of what the call does and why the app is structured the way it is. Every snippet below
is copied or trivially trimmed from the real source files in this repo; none of it is invented.

## Table of Contents

<a name="back-to-top"></a>

1. [Initialize SDK](#expand-initialize-sdk)
2. [Reset Device ID](#expand-reset-device-id)
3. [New Session](#expand-new-session)
4. [Disable SDK](#expand-disable-sdk)
5. [Detach Identity / Detach & Re-Initialize](#expand-detach-identity)
6. [Profile: Attach Identity](#expand-profile-attach-identity)
7. [Custom Event](#expand-custom-event)
8. [Page Tracking (newPage)](#expand-page-tracking)
9. [Product View / Cart Event](#expand-product-view-cart-event)
10. [Content: Interstitial, Inline & Data-Only Spots](#expand-content-spots)
11. [Search: JSON & HTML Spots](#expand-search)
12. [Diagnostics](#expand-diagnostics)
13. [Location & Geofence Monitoring](#expand-location-geofence)
14. [Notifications: Device Token Registration](#expand-notifications)
15. [Server-Side Visitor Events API](#expand-server-side-events)
16. [Server-Side Content API](#expand-server-side-content)

## Framework Versions

| Component | Version | Source |
| --- | --- | --- |
| iOS deployment target | iOS 16.0 | Target triple `<arch>-apple-ios16.0-simulator` passed to `swiftc` in `scripts/build_simulator.sh` |
| `SASCollector.xcframework` (vendored CI 360 iOS SDK) | 1.81.0 | `CFBundleShortVersionString` in `Frameworks/SASCollector.xcframework/ios-arm64/SASCollector.framework/Info.plist` |
| Swift toolchain | Resolved via `xcrun --sdk iphonesimulator --find swiftc`, compiled with `-parse-as-library` (no Xcode project, no pinned Swift language mode) | `scripts/build_simulator.sh` |

## SDK Usage Reference

### Example: Initialize SDK

<details><summary>Click to expand</summary>

<a name="expand-initialize-sdk"></a>

Starts CI 360 collection for the configured tenant. This SDK does not auto-initialize on launch —
`SASCollector.setDeveloperInitialized()` is called once at app startup (see below) specifically to
suppress that default, so collection only begins when the user taps "Initialize CI 360" on Home
with a saved tenant config. The three setters are each guarded by an emptiness check so a partially
filled config doesn't overwrite a previously working value with an empty string.

**Swift:**

```swift
// Sources/SDK.swift
static func prepare() {
    SASCollector.setDeveloperInitialized()
}

static func initialize(tenantId: String, appId: String, tagServer: String) {
    if !tenantId.isEmpty { SASCollector.setTenantId(tenantId) }
    if !appId.isEmpty { SASCollector.setAppId(appId) }
    if !tagServer.isEmpty { SASCollector.setTagServer(tagServer) }
    SASCollector.initializeCollection()
    isInitialized = true
}
```

`prepare()` runs once from `CI360SimpleApp.body.onAppear` (`Sources/App.swift`); `initialize()` is
wired to the Home screen's "Initialize CI 360" row (`Sources/Shell.swift`, `HomeScreen`):

```swift
CI360SDK.initialize(tenantId: config.tenantId, appId: config.appId, tagServer: config.tagServer.isEmpty ? "" : state.mobileTagServer(config.tagServer))
state.toast("Initialize called")
state.log("CI 360", "Initialize called", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Reset Device ID

<details><summary>Click to expand</summary>

<a name="expand-reset-device-id"></a>

Forces the SDK to generate a new on-device identifier, effectively starting a fresh anonymous
visitor while keeping the current tenant/app configuration and session intact. Useful for testing
new-device behavior without reinstalling the app.

**Swift:**

```swift
// Sources/SDK.swift
static func resetDeviceID() {
    SASCollector.resetDeviceId()
}
```

Wired to the Home screen's "Reset Device ID" row (`Sources/Shell.swift`, `HomeScreen`):

```swift
CI360SDK.resetDeviceID()
state.toast("Device ID reset")
state.log("CI 360", "Device ID reset", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: New Session

<details><summary>Click to expand</summary>

<a name="expand-new-session"></a>

Restarts SDK collection under a new session without changing the visitor's identity. There is no
dedicated "new session" API on `SASCollector` — the correct sequence is a full `shutdown()`
followed by `initialize()`, since setters made after initialization never take effect on an
already-running collection layer.

**Swift:**

```swift
// Sources/SDK.swift
static func newSession(tenantId: String, appId: String, tagServer: String) {
    SASCollector.shutdown()
    initialize(tenantId: tenantId, appId: appId, tagServer: tagServer)
}
```

Wired to the Home screen's "New Session" row (`Sources/Shell.swift`, `HomeScreen`):

```swift
CI360SDK.newSession(tenantId: config?.tenantId ?? "", appId: config?.appId ?? "", tagServer: config.map { state.mobileTagServer($0.tagServer) } ?? "")
state.toast("New session started")
state.log("CI 360", "New session started", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Disable SDK

<details><summary>Click to expand</summary>

<a name="expand-disable-sdk"></a>

Fully stops CI 360 collection. `shutdown()` tears down the SDK's networking/session state; the
local `isInitialized` flag is flipped alongside it so this app's own diagnostics guards (which
gate every getter behind `isInitialized`) immediately reflect the new state without waiting on an
SDK callback.

**Swift:**

```swift
// Sources/SDK.swift
static func shutdown() {
    SASCollector.shutdown()
    isInitialized = false
}
```

Wired to the Settings screen's "Disable SDK" row (`Sources/Shell.swift`, `SettingsScreen`):

```swift
CI360SDK.shutdown()
state.toast("SDK shutdown called")
state.log("CI 360", "SDK shutdown called", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Detach Identity / Detach & Re-Initialize

<details><summary>Click to expand</summary>

<a name="expand-detach-identity"></a>

Clears the CI 360 identity bound to this device, dissociating it from any identity previously
attached via Profile. Two variants share one code path: a plain detach leaves the SDK shut down
afterward, while "Detach & Re-Initialize" (`shutdownAndDetachIdentity`) also restarts collection
under a clean identity in one call, flipping `isInitialized` back to `true` only if that succeeds.

**Swift:**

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

One screen serves both "Detach Identity" and "Detach & Re-Initialize", distinguished by the
`reinitialize` flag passed through `Route.detachIdentity(reinitialize:)` (`Sources/SdkControlScreens.swift`,
`DetachIdentityScreen`):

```swift
CI360SDK.detachIdentity(reinitialize: reinitialize) { success in
    DispatchQueue.main.async {
        let message = "\(title) \(success ? "succeeded" : "failed")"
        state.toast(message)
        state.log("CI 360", message, success ? .success : .error)
    }
}
```

[Back to Top](#back-to-top)

</details>

---

### Example: Profile: Attach Identity

<details><summary>Click to expand</summary>

<a name="expand-profile-attach-identity"></a>

Associates a known identity (for example a CRM customer ID) with the current CI 360 visitor, so
subsequent events and content requests can be tied back to that identity server-side. The
completion handler reports both a success flag and an optional message, which the screen surfaces
directly in its toast/log text rather than swallowing it.

**Swift:**

```swift
// Sources/SDK.swift
static func identify(type: String, value: String, completion: @escaping (Bool, String?) -> Void) {
    SASCollector.identity(value, withType: type, withCompletion: completion)
}
```

Wired to the Profile screen (`Sources/SdkControlScreens.swift`, `ProfileScreen`), which also reads
back `deviceID()`/`ci360Id()` afterward so the resulting identifiers are visible immediately:

```swift
CI360SDK.identify(type: type, value: value) { success, message in
    DispatchQueue.main.async {
        let logMessage = "Identity \(success ? "succeeded" : "failed"): \(type)" + (message.map { " (\($0))" } ?? "")
        state.toast(logMessage)
        state.log("Profile", logMessage, success ? .success : .error)
    }
}
```

[Back to Top](#back-to-top)

</details>

---

### Example: Custom Event

<details><summary>Click to expand</summary>

<a name="expand-custom-event"></a>

Sends an arbitrary named app event with a flat string-keyed attribute payload — the general-purpose
event API used for anything that isn't page tracking or a product/cart event. The screen parses a
freeform JSON attributes field into a `[String: String]` before calling the SDK, since
`addAppEvent`'s `data` parameter is string-valued.

**Swift:**

```swift
// Sources/SDK.swift
static func addAppEvent(name: String, attributes: [String: String]) {
    SASCollector.addAppEvent(name, data: attributes)
}
```

Wired to the Custom Event screen (`Sources/EventsScreens.swift`, `CustomEventScreen`):

```swift
CI360SDK.addAppEvent(name: name, attributes: parsed)
state.toast("Sent event: \(name)")
state.log("Events", "Sent event: \(name)", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Page Tracking (newPage)

<details><summary>Click to expand</summary>

<a name="expand-page-tracking"></a>

Records a page-view event for a given URI — CI 360's mobile equivalent of a web page load, used to
track in-app navigation as content the visitor "viewed." This app has no real multi-screen content
site to page through, so the screen just lets a tester type an arbitrary URI string and fire it.

**Swift:**

```swift
// Sources/SDK.swift
static func newPage(_ uri: String) {
    SASCollector.newPage(uri)
}
```

Wired to the newPage Event screen (`Sources/EventsScreens.swift`, `NewPageEventScreen`):

```swift
CI360SDK.newPage(page)
state.toast("Tracked page: \(page)")
state.log("Events", "Tracked page: \(page)", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Product View / Cart Event

<details><summary>Click to expand</summary>

<a name="expand-product-view-cart-event"></a>

A product view is just a plain `addAppEvent` — no dedicated "product" API exists on `SASCollector`,
so the app sends it with a conventional event name and product attributes. A cart event is
different: it goes through `SASCollectorEvent`, a builder object whose `addCartItem(_:)` method
attaches structured cart-line-item data (product ID, name, price, quantity) to the event before it
is added, giving CI 360 a shape it can parse as commerce data rather than an opaque attribute blob.

**Swift:**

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

Wired to the "Product View: Cart Event" screen (`Sources/EventsScreens.swift`,
`ProductViewCartEventScreen`), which has two independent sections/buttons for the two calls:

```swift
// Product View
CI360SDK.addAppEvent(name: name, attributes: parsed)
state.toast("Sent product view event: \(name)")
state.log("Product View", "Sent product view event: \(name)", .success)

// Cart Event
CI360SDK.addCartEvent(name: name, cartItem: parsed)
state.toast("Sent cart event: \(name)")
state.log("Cart Event", "Sent cart event: \(name)", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Content: Interstitial, Inline & Data-Only Spots

<details><summary>Click to expand</summary>

<a name="expand-content-spots"></a>

CI 360 "spots" deliver personalized content by ID. This app exercises all three shapes the SDK
supports. Interstitial and inline spots are rendered by the SDK's own ad view types — the app never
parses their content itself, it just asks the SDK to load and display them. A data-only spot has
no built-in view; the SDK hands back a raw content string (JSON/HTML/plain text) for the app to
render however it wants, which is why `loadSpotData` takes a completion handler rather than
returning a view.

**Swift — data-only spot, via the shared spot-loading helper:**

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

static func registerSpotClicked(_ spotId: String) {
    SASCollector.registerSpotClick(with: spotId)
}
```

`SpotLoader` bridges the SDK's Objective-C `SpotDataHandler` protocol to a Swift closure, and is
kept alive in a static array until its callback fires (`SASCollector` only holds a weak reference):

```swift
// Sources/SDK.swift
final class SpotLoader: NSObject, SpotDataHandler {
    private let completion: (String?, String?) -> Void

    func data(forSpotId spotId: String, withContent content: String) {
        CI360SDK.releaseSpotLoader(self)
        DispatchQueue.main.async { self.completion(content, nil) }
    }
    // noData / failure follow the same pattern
}
```

**Swift — interstitial spot**, loaded and shown full-screen once its ad-delegate callback fires
(`Sources/ContentSearchScreens.swift`, `ContentScreen`):

```swift
let ad = SASCollectorInterstitialAd(spotId: spots.contentInterstitial, withTags: nil)
ad?.delegate = callbacks
interstitial = ad
ad?.load()
// in the delegate's didLoad callback:
if let interstitialAd = ad as? SASCollectorInterstitialAd, let host = HostWindow.topViewController() {
    interstitialAd.show(from: host)
}
```

**Swift — inline spot**, `SASCollectorUIAdView` wrapped in a SwiftUI `UIViewRepresentable`
(`Sources/ContentSearchScreens.swift`, `InlineSpotView`):

```swift
func makeUIView(context: Context) -> SASCollectorUIAdView {
    let host = HostWindow.topViewController() ?? UIViewController()
    let view = SASCollectorUIAdView(for: host, withFrame: CGRect(x: 0, y: 0, width: 320, height: 220), withSpotId: spotId, withTags: nil)!
    view.delegate = context.coordinator
    view.load()
    return view
}
```

**Swift — data-only spot's load/viewable/click flow**, wired to the "Data Only Spot" section
(`Sources/ContentSearchScreens.swift`, `ContentScreen`):

```swift
CI360SDK.loadSpotData(spotId: spots.contentDataOnly) { data, error in
    if let data {
        dataOnlyResponse = data
        CI360SDK.registerSpotViewable(spots.contentDataOnly)
        state.log("Content", "registerSpotViewable() called", .success)
    } else {
        state.log("Content", error ?? "No content", .warning)
    }
}
// "Register Click" button:
CI360SDK.registerSpotClicked(spots.contentDataOnly)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Search: JSON & HTML Spots

<details><summary>Click to expand</summary>

<a name="expand-search"></a>

Search spots are content spots whose raw payload is a search-style result set, delivered as either
JSON or HTML text. This app routes both through the same `loadSpotData` API used for data-only
content spots — the "search" distinction is purely in how the spot is configured server-side and
how this app renders the response (pretty-printed JSON text vs. an embedded `WKWebView`), not a
different SDK call.

**Swift — JSON spot**, pretty-printed for display (`Sources/ContentSearchScreens.swift`,
`SearchScreen`):

```swift
CI360SDK.loadSpotData(spotId: spots.searchJson) { data, error in
    if let data {
        jsonResponse = prettyJson(data)
        CI360SDK.registerSpotViewable(spots.searchJson)
        state.log("Search", "JSON spot rendered and viewable registered", .success)
    } else {
        state.log("Search", error ?? "No content", .warning)
    }
}
// "Register JSON Click" button:
CI360SDK.registerSpotClicked(spots.searchJson)
```

**Swift — HTML spot**, rendered in a `WKWebView` (`Sources/ContentSearchScreens.swift`,
`SearchScreen` / `HtmlView`):

```swift
CI360SDK.loadSpotData(spotId: spots.searchHtml) { data, error in
    if let data {
        htmlContent = looksLikeHtml(data) ? data : "<pre>\(data.htmlEscaped)</pre>"
        CI360SDK.registerSpotViewable(spots.searchHtml)
        state.log("Search", "HTML spot rendered and viewable registered", .success)
    } else {
        state.log("Search", error ?? "No content", .warning)
    }
}
```

```swift
struct HtmlView: UIViewRepresentable {
    let html: String
    func makeUIView(context: Context) -> WKWebView { WKWebView() }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        uiView.loadHTMLString(html, baseURL: nil)
    }
}
```

[Back to Top](#back-to-top)

</details>

---

### Example: Diagnostics

<details><summary>Click to expand</summary>

<a name="expand-diagnostics"></a>

A set of read-only getters that read back live SDK-reported state — device ID, tenant/tag-server
config, CI 360 visitor ID, session ID, and load ID. Every getter is routed through
`CI360SDK.value(fallback:fetch:)`, which returns a safe placeholder instead of calling into the SDK
at all when `isInitialized` is `false`, since several `SASCollector` getters are documented to
throw/crash if `initializeCollection()` was never called.

**Swift:**

```swift
// Sources/SDK.swift
static func value(fallback: String = "-", fetch: () -> String?) -> String {
    guard isInitialized else { return fallback }
    return fetch() ?? fallback
}

static func deviceID() -> String? { SASCollector.deviceId() }
static func tenantID() -> String? { SASCollector.tenantId() }
static func tagServer() -> String? { SASCollector.tagServer() }
static func applicationVersion() -> String { SASCollector.applicationVersion() }
static func ci360Id() -> String { SASCollector.getCi360Id() }
static func sessionID() -> String? { SASCollector.getSessionID() }
static func loadID() -> String? { SASCollector.getLoadID() }
```

Read back on the Diagnostics screen (`Sources/FeatureScreens.swift`, `DiagnosticsScreen`):

```swift
Style.valueRow(label: "App Version", value: CI360SDK.value { CI360SDK.applicationVersion() }, selectable: true),
Style.valueRow(label: "Tenant ID", value: CI360SDK.value { CI360SDK.tenantID() }, selectable: true),
Style.valueRow(label: "Tag Server", value: CI360SDK.value { CI360SDK.tagServer() }, selectable: true),
Style.valueRow(label: "Device ID", value: CI360SDK.value { CI360SDK.deviceID() }, selectable: true),
Style.valueRow(label: "CI 360 ID", value: CI360SDK.value { CI360SDK.ci360Id() }, selectable: true),
Style.valueRow(label: "Session ID", value: CI360SDK.value { CI360SDK.sessionID() }, selectable: true),
Style.valueRow(label: "Load ID", value: CI360SDK.value { CI360SDK.loadID() }, selectable: true),
```

[Back to Top](#back-to-top)

</details>

---

### Example: Location & Geofence Monitoring

<details><summary>Click to expand</summary>

<a name="expand-location-geofence"></a>

Turns on/off CI 360's own location and geofence monitoring, which the SDK uses to trigger
location-based content and events. This app gates the "start" call on the standard iOS runtime
location permission: if when-in-use authorization hasn't been granted yet, it requests it instead
of calling the SDK, since starting monitoring without permission would just silently do nothing.

**Swift:**

```swift
// Sources/SDK.swift
static func startMonitoringLocation() {
    SASCollector.startMonitoringLocation()
}

static func disableLocationMonitoring() {
    SASCollector.disableLocationMonitoring()
}
```

Wired to the Location & Geofence screen (`Sources/FeatureScreens.swift`, `LocationScreen`):

```swift
Style.primaryButton("Start monitoring") {
    let authorization = manager.authorizationStatus
    guard authorization == .authorizedWhenInUse || authorization == .authorizedAlways else {
        manager.requestWhenInUseAuthorization()
        state.toast("Location permission requested")
        state.log("Location", "Location permission requested", .warning)
        return
    }
    CI360SDK.startMonitoringLocation()
    state.toast("Requested location monitoring")
    state.log("Location", "Requested location monitoring", .success)
},
Style.dangerButton("Stop monitoring") {
    CI360SDK.disableLocationMonitoring()
    state.toast("Stopped location monitoring")
    state.log("Location", "Stopped location monitoring", .success)
},
```

[Back to Top](#back-to-top)

</details>

---

### Example: Notifications: Device Token Registration

<details><summary>Click to expand</summary>

<a name="expand-notifications"></a>

Registers this device's APNs token with CI 360 so it can target push/in-app messages at it. Since
`SASCollector.register(forMobileMessages:...)` expects raw `Data`, and this screen's token field is
a pasted hex string (for testing without a live push provider), the app converts hex text back to
`Data` before calling the SDK. Separately, at launch, `AppDelegate` registers itself as the SDK's
mobile-messaging delegate so incoming push/in-app message callbacks (dismissed / action) land in
this app's message inbox.

**Swift — token registration:**

```swift
// Sources/SDK.swift
static func registerForMobileMessages(token: String, completion: @escaping (Bool) -> Void) {
    guard let data = Data(hexString: token) else {
        completion(false)
        return
    }
    SASCollector.register(forMobileMessages: data, completionHandler: { completion(true) }, failureHandler: { completion(false) })
}

static func unregisterForMobileMessages(completion: @escaping (Bool) -> Void) {
    SASCollector.unregisterForMobileMessages(completion: completion)
}
```

Wired to the Notifications screen (`Sources/FeatureScreens.swift`, `NotificationsScreen`):

```swift
CI360SDK.registerForMobileMessages(token: value) { success in
    state.toast(success ? "Token registered" : "Token registration failed")
    state.log("Notifications", success ? "Token registered" : "Token registration failed", success ? .success : .error)
}
```

**Swift — delegate setup at launch** (`Sources/App.swift`, `AppDelegate.configureMobileMessaging`),
run once if the "notifications" module is enabled:

```swift
func configureMobileMessaging() {
    CI360SDK.setAllowForegroundPushNotifications(true)
    CI360SDK.setMobileMessagingDelegate(self)
}
```

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Visitor Events API

<details><summary>Click to expand</summary>

<a name="expand-server-side-events"></a>

Sends a visitor "load" event directly to CI 360's server-side REST gateway over plain HTTP —
independent of the on-device SDK entirely, no `SASCollector` call involved. Useful for
server-to-server or batch scenarios where an on-device SDK isn't available. The request body is
built by hand as an ISO-8601-timestamped JSON object; the client is a bare `URLSession` call made
synchronous via a semaphore so screen code can call it like any other throwing function.

**Swift — request-body shaping:**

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

**Swift — sending it** (`Sources/ServerSide.swift`, `ServerSideClient`):

```swift
func sendVisitorEvent(config: ServerConfig, visitorId: String, uri: String, appId: String) throws -> ServerResponse {
    try request(
        method: "POST",
        url: ServerSideContract.visitorEventsURL(config, visitorId: visitorId),
        config: config,
        body: ServerSideContract.loadEvent(uri: uri, appId: appId),
        contentType: "application/x-ndjson"
    )
}
```

Wired to the Server-Side APIs screen (`Sources/ServerScreens.swift`, `ServerEventsScreen`):

```swift
let result = try state.serverSideClient.sendVisitorEvent(config: config, visitorId: visitor, uri: requestUri, appId: appId)
response = "HTTP \(result.status)\n\(result.body)"
state.toast("Server responded: \(result.status)")
state.log("Server-Side APIs", "Visitor event succeeded: HTTP \(result.status)", .success)
```

[Back to Top](#back-to-top)

</details>

---

### Example: Server-Side Content API

<details><summary>Click to expand</summary>

<a name="expand-server-side-content"></a>

Fetches personalized spot content directly from the server-side gateway for a given identity —
again with no on-device SDK call involved. This is the server-side counterpart to the Content
screen's `loadSpotData`, useful when content needs to be resolved outside the app (for example, in
a push-notification payload builder or a companion service) using the same tenant/spot
configuration.

**Swift — URL building** (`Sources/ServerSide.swift`, `ServerSideContract`):

```swift
static func contentURL(_ config: ServerConfig, idType: String, idValue: String, spotKey: String) -> String {
    "\(gateway(config.gatewayHost))/t/content/\(segment(config.externalTenantId))/id_type=\(segment(idType))/id_value=\(segment(idValue))/spotkey=\(segment(spotKey))"
}
```

**Swift — fetching it** (`Sources/ServerSide.swift`, `ServerSideClient`):

```swift
func fetchContent(config: ServerConfig, idType: String, idValue: String, spotKey: String) throws -> ServerResponse {
    try request(method: "GET", url: ServerSideContract.contentURL(config, idType: idType, idValue: idValue, spotKey: spotKey), config: config)
}
```

Wired to the Server-Side Content screen (`Sources/ServerScreens.swift`, `ServerContentScreen`),
which defaults the identity value to the SDK's own `ci360Id()` so a quick test round-trips against
this device's real visitor ID:

```swift
let result = try state.serverSideClient.fetchContent(config: config, idType: identityType, idValue: idValue, spotKey: spots.serverSideContent)
response = "HTTP \(result.status)\n\(result.body)"
state.toast("Server responded: \(result.status)")
state.log("Server-Side Content", "Fetch succeeded: HTTP \(result.status)", .success)
```

[Back to Top](#back-to-top)

</details>

---

All 16 reference capabilities are implemented in this app — none were skipped, since this native
app is the source of truth the other sample apps in this monorepo are compared against.
