import Foundation
import Combine
import SwiftUI

/// Central app state -- owns the module-enable set (live-polled from modules.json, same ~1s
/// cadence as Android's Handler-based moduleWatcher) plus the shared stores and the toast
/// overlay. Injected as a single @StateObject/@EnvironmentObject; SwiftUI recomputes any screen
/// reading `enabledModules` automatically when it changes -- no manual refresh needed, which is
/// the whole point of this app (module changes "just appear").
final class AppState: ObservableObject {
    @Published var enabledModules: Set<String> = ModuleConfig.enabled()
    @Published var toastMessage: String?
    @Published var selectedTab: String = "home"
    @Published var homePath: [Route] = []
    @Published var settingsPath: [Route] = []

    let debugLog = DebugLogStore()
    let tenantStore = TenantConfigStore()
    let spotStore = SpotSettingsStore()
    let messageInbox = MessageInboxStore()
    let serverSideClient = ServerSideClient()

    private var timer: Timer?
    private var lastModified: Date?

    func startWatching() {
        lastModified = try? FileManager.default.attributesOfItem(atPath: ModuleConfig.modulesFileURL.path)[.modificationDate] as? Date
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.pollModulesFile()
        }
    }

    private func pollModulesFile() {
        let modified = (try? FileManager.default.attributesOfItem(atPath: ModuleConfig.modulesFileURL.path)[.modificationDate] as? Date) ?? nil
        if modified != lastModified {
            lastModified = modified
            let fresh = ModuleConfig.enabled()
            if fresh != enabledModules {
                enabledModules = fresh
            }
        }
    }

    /// Android never logs Toast text to logcat separately -- it mirrors it as a debug print so
    /// the log stream shows a clean trail of app-level actions. Same here via NSLog, plus a
    /// transient on-screen bubble matching the reference app's FeedbackStore look.
    func toast(_ message: String) {
        NSLog("CI360Simple: %@", message)
        withAnimation(.easeOut(duration: 0.18)) { toastMessage = message }
        let shown = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.toastMessage == shown else { return }
            withAnimation(.easeOut(duration: 0.18)) { self.toastMessage = nil }
        }
    }

    func log(_ source: String, _ message: String, _ level: DebugLevel = .info) {
        debugLog.add(source: source, message: message, level: level)
    }

    /// The SDK wants the /t/mobile suffix; the stored value stays the plain base URL. Ports
    /// Android's mobileTagServer().
    func mobileTagServer(_ value: String) -> String {
        var base = value.trimmingCharacters(in: .whitespaces)
        while base.hasSuffix("/") { base.removeLast() }
        while let range = base.range(of: "(?:/t/mobile)+$", options: [.regularExpression, .caseInsensitive]) {
            base.removeSubrange(range)
        }
        return base.isEmpty ? base : "\(base)/t/mobile"
    }
}

/// Toast bubble overlay -- black 84%-opacity capsule, matches the reference Swift app's
/// FeedbackStore visual (see ContentView.swift root ZStack in the design reference).
struct ToastOverlay: View {
    let message: String?

    var body: some View {
        VStack {
            Spacer()
            if let message {
                Text(message)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.84))
                    .clipShape(Capsule())
                    .padding(.bottom, 58)
                    .transition(.opacity)
            }
        }
    }
}

/// JSON attribute-string parsing helper -- ports Android's jsonToStringMap().
func jsonToStringMap(_ json: String) -> [String: String]? {
    guard let data = json.data(using: .utf8),
          let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    else { return nil }
    var map: [String: String] = [:]
    for (key, value) in parsed {
        if let string = value as? String {
            map[key] = string
        } else if let data = try? JSONSerialization.data(withJSONObject: value), let text = String(data: data, encoding: .utf8) {
            map[key] = text
        } else {
            map[key] = "\(value)"
        }
    }
    return map
}

func prettyJson(_ value: String) -> String {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.hasPrefix("{") || trimmed.hasPrefix("["),
          let data = trimmed.data(using: .utf8),
          let object = try? JSONSerialization.jsonObject(with: data),
          let pretty = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted]),
          let text = String(data: pretty, encoding: .utf8)
    else { return value }
    return text
}

func looksLikeHtml(_ value: String) -> Bool {
    let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    return normalized.hasPrefix("<!doctype html") || normalized.hasPrefix("<html") || normalized.contains("<body")
}
