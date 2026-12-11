import Foundation
import Combine

// MARK: - Debug Log (ports DebugLogStore.kt)

enum DebugLevel: String, CaseIterable {
    case info = "INFO", debug = "DEBUG", success = "SUCCESS", warning = "WARNING", error = "ERROR"
}

struct DebugEntry: Identifiable {
    let id: Int
    let time: String
    let source: String
    let level: DebugLevel
    let message: String
}

/// In-memory ring buffer of recent SDK/app actions, shown on the Debug Log screen. Mirrors the
/// Android app's DebugLogStore (capacity 200, newest first).
final class DebugLogStore: ObservableObject {
    @Published private(set) var entries: [DebugEntry] = []
    private var nextId = 1
    private let capacity = 200
    private static let timeFormat: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    func add(source: String, message: String, level: DebugLevel = .info) {
        entries.insert(DebugEntry(id: nextId, time: Self.timeFormat.string(from: Date()), source: source, level: level, message: message), at: 0)
        nextId += 1
        if entries.count > capacity { entries.removeLast(entries.count - capacity) }
    }

    func snapshot(levels: Set<DebugLevel> = Set(DebugLevel.allCases)) -> [DebugEntry] {
        entries.filter { levels.contains($0.level) }
    }

    func clear() { entries.removeAll() }
}

// MARK: - Tenant config (ports TenantConfig.kt)

struct TenantConfig {
    var tenantId: String
    var appId: String
    var tagServer: String
}

/// One record only -- deliberately no preset list, no active/inactive concept. Mirrors the
/// Android app's TenantConfigStore (SharedPreferences -> UserDefaults here).
final class TenantConfigStore: ObservableObject {
    @Published private(set) var current: TenantConfig?
    private let defaults = UserDefaults.standard
    private let tenantKey = "ci360_tenant_config_tenantId"
    private let appKey = "ci360_tenant_config_appId"
    private let tagServerKey = "ci360_tenant_config_tagServer"

    init() { reload() }

    private func reload() {
        let tenantId = defaults.string(forKey: tenantKey) ?? ""
        let appId = defaults.string(forKey: appKey) ?? ""
        let tagServer = defaults.string(forKey: tagServerKey) ?? ""
        if tenantId.isEmpty && appId.isEmpty && tagServer.isEmpty {
            current = nil
        } else {
            current = TenantConfig(tenantId: tenantId, appId: appId, tagServer: tagServer)
        }
    }

    func save(_ config: TenantConfig) {
        defaults.set(config.tenantId, forKey: tenantKey)
        defaults.set(config.appId, forKey: appKey)
        defaults.set(config.tagServer, forKey: tagServerKey)
        reload()
    }

    func clear() {
        defaults.removeObject(forKey: tenantKey)
        defaults.removeObject(forKey: appKey)
        defaults.removeObject(forKey: tagServerKey)
        reload()
    }
}

// MARK: - Spot settings (ports SpotSettingsStore.kt)

struct SpotSettings {
    var contentInline = "InlineSpot"
    var contentInterstitial = "InterstitialSpot"
    var contentDataOnly = "DataOnlySpot"
    var searchJson = "JsonSpot"
    var searchHtml = "HtmlSpot"
    var serverSideContent = "ServerSideSpot"
}

/// Spot IDs the Content, Search, and Server-Side Content screens read from -- editable on the
/// Spot Definitions screen. Mirrors the Android app's SpotSettingsStore.
final class SpotSettingsStore: ObservableObject {
    @Published private(set) var current = SpotSettings()
    private let defaults = UserDefaults.standard
    private let prefix = "ci360_spot_settings_"

    init() { reload() }

    private func value(_ key: String, fallback: String) -> String {
        let stored = defaults.string(forKey: prefix + key)?.trimmingCharacters(in: .whitespaces) ?? ""
        return stored.isEmpty ? fallback : stored
    }

    private func reload() {
        let defaultsValue = SpotSettings()
        current = SpotSettings(
            contentInline: value("contentInline", fallback: defaultsValue.contentInline),
            contentInterstitial: value("contentInterstitial", fallback: defaultsValue.contentInterstitial),
            contentDataOnly: value("contentDataOnly", fallback: defaultsValue.contentDataOnly),
            searchJson: value("searchJson", fallback: defaultsValue.searchJson),
            searchHtml: value("searchHtml", fallback: defaultsValue.searchHtml),
            serverSideContent: value("serverSideContent", fallback: defaultsValue.serverSideContent)
        )
    }

    func save(_ settings: SpotSettings) {
        defaults.set(settings.contentInline.trimmingCharacters(in: .whitespaces), forKey: prefix + "contentInline")
        defaults.set(settings.contentInterstitial.trimmingCharacters(in: .whitespaces), forKey: prefix + "contentInterstitial")
        defaults.set(settings.contentDataOnly.trimmingCharacters(in: .whitespaces), forKey: prefix + "contentDataOnly")
        defaults.set(settings.searchJson.trimmingCharacters(in: .whitespaces), forKey: prefix + "searchJson")
        defaults.set(settings.searchHtml.trimmingCharacters(in: .whitespaces), forKey: prefix + "searchHtml")
        defaults.set(settings.serverSideContent.trimmingCharacters(in: .whitespaces), forKey: prefix + "serverSideContent")
        reload()
    }

    func reset() {
        for key in ["contentInline", "contentInterstitial", "contentDataOnly", "searchJson", "searchHtml", "serverSideContent"] {
            defaults.removeObject(forKey: prefix + key)
        }
        reload()
    }
}

// MARK: - Message inbox (ports MessageInboxStore.kt)

enum MessageKind: String { case push = "PUSH", inApp = "IN_APP" }
enum MessageStatus: String { case action = "ACTION", dismissed = "DISMISSED" }

struct MessageEntry: Identifiable {
    let id = UUID()
    let kind: MessageKind
    let status: MessageStatus
    let time: String
    let link: String?
}

/// In-memory inbox of CI 360 mobile-messaging callbacks (push + in-app), shown on the
/// Notifications screen. Mirrors the Android app's MessageInboxStore (capacity 100).
final class MessageInboxStore: ObservableObject {
    @Published private(set) var entries: [MessageEntry] = []
    private let capacity = 100
    private static let timeFormat: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US")
        return formatter
    }()

    func add(_ kind: MessageKind, _ status: MessageStatus, link: String? = nil) {
        entries.insert(MessageEntry(kind: kind, status: status, time: Self.timeFormat.string(from: Date()), link: link), at: 0)
        if entries.count > capacity { entries.removeLast(entries.count - capacity) }
    }

    func clear() { entries.removeAll() }
}
