import SwiftUI

/// Every pushable sub-screen, matching Android's pushScreen(...) call sites -- programmatic
/// push via NavigationStack path so cardRow's single onClick closure can navigate exactly like
/// Android's, without every row needing to be a NavigationLink.
enum Route: Hashable {
    case config
    case detachIdentity(reinitialize: Bool)
    case profile
    case spotDefinitions
    case eventsHub
    case customEvent
    case newPageEvent
    case productViewCartEvent
    case notifications
    case content
    case search
    case diagnostics
    case location
    case serverEvents
    case serverContent
    case debugLog
}

@ViewBuilder
func destinationView(for route: Route) -> some View {
    switch route {
    case .config: ConfigScreen()
    case .detachIdentity(let reinitialize): DetachIdentityScreen(reinitialize: reinitialize)
    case .profile: ProfileScreen()
    case .spotDefinitions: SpotDefinitionsScreen()
    case .eventsHub: EventsHubScreen()
    case .customEvent: CustomEventScreen()
    case .newPageEvent: NewPageEventScreen()
    case .productViewCartEvent: ProductViewCartEventScreen()
    case .notifications: NotificationsScreen()
    case .content: ContentScreen()
    case .search: SearchScreen()
    case .diagnostics: DiagnosticsScreen()
    case .location: LocationScreen()
    case .serverEvents: ServerEventsScreen()
    case .serverContent: ServerContentScreen()
    case .debugLog: DebugLogScreen()
    }
}

/// Root shell: dynamic tab bar (home/info/settings are toggleable module ids just like any SDK
/// module), each wrapped in its own NavigationStack so the tab bar stays visible while drilled
/// into a sub-screen. With zero tabs enabled, even the tab bar itself is hidden.
struct RootView: View {
    @EnvironmentObject var state: AppState

    private var visibleTabs: [String] {
        ["home", "info", "settings"].filter { state.enabledModules.contains($0) }
    }

    var body: some View {
        ZStack {
            if visibleTabs.isEmpty {
                EmptyShellView()
            } else {
                TabView(selection: $state.selectedTab) {
                    if visibleTabs.contains("home") {
                        TabRoot(path: $state.homePath) { HomeScreen() }
                            .tabItem { Label("Home", systemImage: "house") }
                            .tag("home")
                    }
                    if visibleTabs.contains("info") {
                        TabRoot(path: .constant([])) { InfoScreen() }
                            .tabItem { Label("Info", systemImage: "info.circle") }
                            .tag("info")
                    }
                    if visibleTabs.contains("settings") {
                        TabRoot(path: $state.settingsPath) { SettingsScreen() }
                            .tabItem { Label("Settings", systemImage: "gearshape") }
                            .tag("settings")
                    }
                }
                .tint(.ci360Primary)
                .onAppear {
                    if !visibleTabs.contains(state.selectedTab) {
                        state.selectedTab = visibleTabs.first ?? "home"
                    }
                }
                .onChange(of: visibleTabs) { tabs in
                    if !tabs.contains(state.selectedTab) {
                        state.selectedTab = tabs.first ?? "home"
                    }
                }
            }
            ToastOverlay(message: state.toastMessage)
        }
    }
}

/// One tab's own NavigationStack + toolbar styling (primary-blue bar, white title) -- SwiftUI
/// equivalent of Android's shared toolbar + per-screen back-stack.
private struct TabRoot<Root: View>: View {
    @Binding var path: [Route]
    @ViewBuilder let root: () -> Root

    var body: some View {
        NavigationStack(path: $path) {
            root()
                .ci360NavBar()
                .navigationDestination(for: Route.self) { destinationView(for: $0).ci360NavBar() }
        }
    }
}

struct EmptyShellView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("No modules enabled")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.ci360Text)
            Text("Waiting for modules.json to enable at least one module.")
                .font(.system(size: 14))
                .foregroundColor(.ci360Muted)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.ci360Background.ignoresSafeArea())
    }
}

// MARK: - Home

struct HomeScreen: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        let enabled = state.enabledModules

        var sdkControlRows: [AnyView] = []
        if enabled.contains("initialize") {
            sdkControlRows.append(Style.cardRow(title: "Initialize CI 360", subtitle: "Initialize CI 360 mobile SDK", iconId: "initialize") {
                guard let config = state.tenantStore.current else {
                    state.toast("Save a tenant config first")
                    state.log("CI 360", "Save a tenant config first", .warning)
                    return
                }
                CI360SDK.initialize(tenantId: config.tenantId, appId: config.appId, tagServer: config.tagServer.isEmpty ? "" : state.mobileTagServer(config.tagServer))
                state.toast("Initialize called")
                state.log("CI 360", "Initialize called", .success)
            })
        }
        if enabled.contains("resetDeviceId") {
            sdkControlRows.append(Style.cardRow(title: "Reset Device ID", subtitle: "Reset the CI 360 device ID", iconId: "resetDeviceId") {
                CI360SDK.resetDeviceID()
                state.toast("Device ID reset")
                state.log("CI 360", "Device ID reset", .success)
            })
        }
        if enabled.contains("detachIdentity") {
            sdkControlRows.append(Style.cardRow(title: "Detach Identity", subtitle: "Detach the current CI 360 identity", navigable: true, iconId: "detachIdentity") {
                state.homePath.append(.detachIdentity(reinitialize: false))
            })
        }
        if enabled.contains("detachReinitialize") {
            sdkControlRows.append(Style.cardRow(title: "Detach & Re-Initialize", subtitle: "Detach identity and initialize CI 360", navigable: true, iconId: "detachReinitialize") {
                state.homePath.append(.detachIdentity(reinitialize: true))
            })
        }
        if enabled.contains("newSession") {
            sdkControlRows.append(Style.cardRow(title: "New Session", subtitle: "Restart SDK collection without changing identity", iconId: "newSession") {
                let config = state.tenantStore.current
                CI360SDK.newSession(tenantId: config?.tenantId ?? "", appId: config?.appId ?? "", tagServer: config.map { state.mobileTagServer($0.tagServer) } ?? "")
                state.toast("New session started")
                state.log("CI 360", "New session started", .success)
            })
        }
        if enabled.contains("spotDefinitions") {
            sdkControlRows.append(Style.cardRow(title: "Spot Definitions", subtitle: "Edit content and search Spot IDs", navigable: true, iconId: "spotDefinitions") {
                state.homePath.append(.spotDefinitions)
            })
        }

        var featureRows: [AnyView] = []
        if enabled.contains("profile") {
            featureRows.append(Style.cardRow(title: "Profile", subtitle: "Associate a known identity with this visitor", navigable: true, iconId: "profile") { state.homePath.append(.profile) })
        }
        if enabled.contains("events") {
            featureRows.append(Style.cardRow(title: "Events", subtitle: "Send mobile app events", navigable: true, iconId: "events") { state.homePath.append(.eventsHub) })
        }
        if enabled.contains("notifications") {
            featureRows.append(Style.cardRow(title: "Notifications", subtitle: "In-app and push message inbox", navigable: true, iconId: "notifications") { state.homePath.append(.notifications) })
        }
        if enabled.contains("content") {
            featureRows.append(Style.cardRow(title: "Content", subtitle: "Interstitial, inline, and data-only spots", navigable: true, iconId: "content") { state.homePath.append(.content) })
        }
        if enabled.contains("search") {
            featureRows.append(Style.cardRow(title: "Search", subtitle: "JSON and HTML search spots", navigable: true, iconId: "search") { state.homePath.append(.search) })
        }
        if enabled.contains("diagnostics") {
            featureRows.append(Style.cardRow(title: "Diagnostics", subtitle: "SDK values, runtime config, permissions", navigable: true, iconId: "diagnostics") { state.homePath.append(.diagnostics) })
        }
        if enabled.contains("location") {
            featureRows.append(Style.cardRow(title: "Location & Geofence", subtitle: "Start or stop CI 360 location monitoring", navigable: true, iconId: "location") { state.homePath.append(.location) })
        }
        if enabled.contains("serverEvents") {
            featureRows.append(Style.cardRow(title: "Server-Side APIs", subtitle: "Send visitor events via the server-side gateway", navigable: true, iconId: "serverEvents") { state.homePath.append(.serverEvents) })
        }
        if enabled.contains("serverContent") {
            featureRows.append(Style.cardRow(title: "Server-Side Content", subtitle: "Fetch content via the server-side gateway", navigable: true, iconId: "serverContent") { state.homePath.append(.serverContent) })
        }

        return ScreenScroll {
            Style.screenHeader(iconId: "home", title: "Home Screen")
            Style.divider
            if sdkControlRows.isEmpty && featureRows.isEmpty {
                Style.sectionLabel("SDK Control")
                Style.cardGroup { [Style.cardRow(title: "No modules enabled", subtitle: "Push a modules.json to enable one")] }
            } else {
                if !sdkControlRows.isEmpty {
                    Style.sectionLabel("SDK Control")
                    Style.cardGroup { sdkControlRows }
                }
                if !featureRows.isEmpty {
                    Style.sectionLabel("Features")
                    Style.cardGroup { featureRows }
                }
            }
        }
    }
}

// MARK: - Info

struct InfoScreen: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        let config = state.tenantStore.current
        let deviceId = CI360SDK.deviceID()?.trimmingCharacters(in: .whitespaces).nilIfEmpty ?? "Unavailable"

        return ScreenScroll {
            Style.screenHeader(iconId: "info", title: "Info")
            Style.divider
            Style.sectionLabel("Application")
            Style.cardGroup {
                [
                    Style.valueRow(label: "Application", value: "CI 360 Sample Mobile App"),
                    Style.valueRow(label: "Tenant ID", value: config?.tenantId.nilIfEmpty ?? "-"),
                    Style.valueRow(label: "App ID", value: config?.appId.nilIfEmpty ?? "-"),
                    Style.valueRow(label: "Tag Server", value: config?.tagServer.nilIfEmpty ?? "-"),
                    Style.valueRow(label: "Device ID", value: deviceId, selectable: true),
                ]
            }
        }
    }
}

// MARK: - Settings

struct SettingsScreen: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        let enabled = state.enabledModules
        var sdkControlRows: [AnyView] = []
        if enabled.contains("debugLog") {
            sdkControlRows.append(Style.cardRow(title: "Debug Log", subtitle: "View recent SDK and app activity", navigable: true, iconId: "debug") {
                state.settingsPath.append(.debugLog)
            })
        }
        if enabled.contains("disableSdk") {
            sdkControlRows.append(Style.cardRow(title: "Disable SDK", subtitle: "Turn CI 360 collection off", iconId: "disable") {
                CI360SDK.shutdown()
                state.toast("SDK shutdown called")
                state.log("CI 360", "SDK shutdown called", .success)
            })
        }

        return ScreenScroll {
            Style.screenHeader(iconId: "settings", title: "Settings")
            Style.divider
            Style.sectionLabel("Settings")
            Style.cardGroup {
                [Style.cardRow(title: "App Configuration", subtitle: "Tenant ID, App ID, Tag Server", navigable: true) {
                    state.settingsPath.append(.config)
                }]
            }
            if !sdkControlRows.isEmpty {
                Style.sectionLabel("SDK Control")
                Style.cardGroup { sdkControlRows }
            }
        }
    }
}

// MARK: - App Configuration

struct ConfigScreen: View {
    @EnvironmentObject var state: AppState
    @State private var tenantId = ""
    @State private var appId = ""
    @State private var tagServer = ""

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "config", title: "App Configuration")
            Style.divider
            Style.sectionLabel("App Configuration")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Tenant ID", text: $tenantId),
                    Style.fieldRow(label: "App ID", text: $appId),
                    Style.fieldRow(label: "Tag Server", text: $tagServer),
                ]
            }
            Style.buttonRow {
                [
                    Style.primaryButton("Save") {
                        state.tenantStore.save(TenantConfig(tenantId: tenantId.trimmingCharacters(in: .whitespaces), appId: appId.trimmingCharacters(in: .whitespaces), tagServer: tagServer.trimmingCharacters(in: .whitespaces)))
                        state.toast("Saved")
                    },
                    Style.dangerButton("Clear") {
                        state.tenantStore.clear()
                        tenantId = ""
                        appId = ""
                        tagServer = ""
                        state.toast("Tenant cleared")
                    },
                ]
            }
        }
        .onAppear {
            if let current = state.tenantStore.current {
                tenantId = current.tenantId
                appId = current.appId
                tagServer = current.tagServer
            }
        }
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

/// Primary-blue bar, white title -- and the title text never changes per screen, matching
/// Android's toolbar (set once in onCreate to "CI 360 Sample Mobile App", never updated
/// per-screen; each screen's own name only appears in Style.screenHeader inside the content).
extension View {
    func ci360NavBar() -> some View {
        self
            .navigationTitle("CI 360 Sample Mobile App")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.ci360Primary, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
