import Foundation

/// Which Home/Info/Settings modules are enabled -- read from a JSON file an external tool
/// pushes into this app's own Documents directory (mirrors the Android app's ModuleConfig.kt,
/// which reads the same shape of file from its external files dir via adb push; here the
/// equivalent push is `xcrun simctl get_app_container ... data` + scp into Documents).
/// Missing or unreadable file means "everything enabled" -- the same safe default as Android.
enum ModuleConfig {
    // "productViewCartEvent" is not its own toggle -- it's grouped under "events", alongside
    // Custom Event and newPage Event (all three reached from the Events hub screen). "home"/
    // "info"/"settings" are the bottom-tab-bar tabs themselves -- each independently toggleable
    // too, so the tab bar can build up tab-by-tab instead of appearing all at once.
    static let all: [String] = [
        "home", "info", "settings",
        "initialize", "resetDeviceId", "disableSdk", "events", "debugLog",
        "profile", "notifications", "content", "search", "diagnostics", "location",
        "detachIdentity", "detachReinitialize", "newSession", "spotDefinitions",
        "serverEvents", "serverContent",
    ]

    static var modulesFileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("modules.json")
    }

    static func enabled() -> Set<String> {
        guard let data = try? Data(contentsOf: modulesFileURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let array = json["enabled"] as? [String]
        else {
            return Set(all)
        }
        return Set(array)
    }
}
