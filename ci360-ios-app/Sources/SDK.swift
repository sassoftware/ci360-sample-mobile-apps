import Foundation

/// Thin Swift façade over the real SASCollector iOS SDK (imported via the bridging header),
/// mirroring the exact call sites the Android app makes against com.sas.mkt.mobile.sdk.SASCollector
/// -- same actions, same button labels, same log/toast text on both platforms.
enum CI360SDK {
    /// Tracked client-side, same as Android's SASCollector.getInstance().isInitialized() guard --
    /// several SASCollector getters throw/crash if initializeCollection() was never called.
    static var isInitialized = false

    /// Called once at app launch so tapping "Initialize CI 360" on Home is the thing that
    /// actually starts collection, matching Android's explicit initialize() button flow instead
    /// of iOS's normal auto-init-on-launch default.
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

    static func resetDeviceID() {
        SASCollector.resetDeviceId()
    }

    static func shutdown() {
        SASCollector.shutdown()
        isInitialized = false
    }

    static func newSession(tenantId: String, appId: String, tagServer: String) {
        SASCollector.shutdown()
        initialize(tenantId: tenantId, appId: appId, tagServer: tagServer)
    }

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

    static func identify(type: String, value: String, completion: @escaping (Bool, String?) -> Void) {
        SASCollector.identity(value, withType: type, withCompletion: completion)
    }

    static func newPage(_ uri: String) {
        SASCollector.newPage(uri)
    }

    static func addAppEvent(name: String, attributes: [String: String]) {
        SASCollector.addAppEvent(name, data: attributes)
    }

    static func addCartEvent(name: String, cartItem: [String: String]) {
        let event = SASCollectorEvent(key: name)
        _ = event.addCartItem(cartItem)
        SASCollector.addAppEvent(event)
    }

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

    static func loadSpotData(spotId: String, completion: @escaping (String?, String?) -> Void) {
        let handler = SpotLoader(completion: completion)
        spotLoaders.append(handler)
        SASCollector.loadSpotData(spotId, withCompletionHandler: handler)
    }

    /// Handlers must be kept alive until their callback fires -- SASCollector only holds a weak/
    /// unretained reference, same reasoning as Android's spotCallbacks mutableSet.
    private static var spotLoaders: [SpotLoader] = []

    fileprivate static func releaseSpotLoader(_ loader: SpotLoader) {
        spotLoaders.removeAll { $0 === loader }
    }

    static func registerSpotViewable(_ spotId: String) {
        SASCollector.registerSpotViewable(with: spotId)
    }

    static func registerSpotClicked(_ spotId: String) {
        SASCollector.registerSpotClick(with: spotId)
    }

    static func startMonitoringLocation() {
        SASCollector.startMonitoringLocation()
    }

    static func disableLocationMonitoring() {
        SASCollector.disableLocationMonitoring()
    }

    static func setAllowForegroundPushNotifications(_ allow: Bool) {
        SASCollector.setAllowForegroundPushNotifications(allow)
    }

    static func setMobileMessagingDelegate(_ delegate: SASMobileMessagingDelegate2?) {
        SASCollector.setMobileMessagingDelegate2(delegate)
    }

    // MARK: Diagnostics / getters -- all return a safe fallback if the SDK was never initialized.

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
}

/// Bridges SASCollector's Objective-C SpotDataHandler protocol to a Swift closure -- SwiftUI
/// equivalent of Android's anonymous SASCollector.SpotDataCallback object.
final class SpotLoader: NSObject, SpotDataHandler {
    private let completion: (String?, String?) -> Void

    init(completion: @escaping (String?, String?) -> Void) {
        self.completion = completion
    }

    func data(forSpotId spotId: String, withContent content: String) {
        CI360SDK.releaseSpotLoader(self)
        DispatchQueue.main.async { self.completion(content, nil) }
    }

    func noData(forSpotId spotId: String) {
        CI360SDK.releaseSpotLoader(self)
        DispatchQueue.main.async { self.completion(nil, "No content for spot") }
    }

    func failure(forSpotId spotId: String, withErrorCode errorCode: Int, andErrorMessage errorMessage: String) {
        CI360SDK.releaseSpotLoader(self)
        DispatchQueue.main.async { self.completion(nil, "\(errorCode) \(errorMessage)") }
    }
}

private extension Data {
    /// Converts a pasted hex token string (as shown/copyable elsewhere in this app) back into
    /// the raw device-token Data the real SDK call expects.
    init?(hexString: String) {
        let clean = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard clean.count % 2 == 0, !clean.isEmpty else { return nil }
        var data = Data(capacity: clean.count / 2)
        var index = clean.startIndex
        while index < clean.endIndex {
            let next = clean.index(index, offsetBy: 2)
            guard let byte = UInt8(clean[index..<next], radix: 16) else { return nil }
            data.append(byte)
            index = next
        }
        self = data
    }
}
