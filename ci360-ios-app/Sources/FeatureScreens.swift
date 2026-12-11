import SwiftUI
import CoreLocation
import UserNotifications

struct DiagnosticsScreen: View {
    @EnvironmentObject var state: AppState
    @State private var refreshTick = 0

    var body: some View {
        let activeTenant = state.tenantStore.current
        let status = LocationPermission.status()

        return ScreenScroll {
            Style.screenHeader(iconId: "diagnostics", title: "Diagnostics")
            Style.divider

            Style.sectionLabel("SDK Values")
            if !CI360SDK.isInitialized {
                Style.cardGroup { [Style.cardRow(title: "Not initialized yet", subtitle: "Tap Initialize CI 360 on Home first, then Refresh")] }
            } else {
                Style.cardGroup {
                    [
                        Style.valueRow(label: "App Version", value: CI360SDK.value { CI360SDK.applicationVersion() }, selectable: true),
                        Style.valueRow(label: "Tenant ID", value: CI360SDK.value { CI360SDK.tenantID() }, selectable: true),
                        Style.valueRow(label: "Tag Server", value: CI360SDK.value { CI360SDK.tagServer() }, selectable: true),
                        Style.valueRow(label: "Device ID", value: CI360SDK.value { CI360SDK.deviceID() }, selectable: true),
                        Style.valueRow(label: "CI 360 ID", value: CI360SDK.value { CI360SDK.ci360Id() }, selectable: true),
                        Style.valueRow(label: "Session ID", value: CI360SDK.value { CI360SDK.sessionID() }, selectable: true),
                        Style.valueRow(label: "Load ID", value: CI360SDK.value { CI360SDK.loadID() }, selectable: true),
                    ]
                }
            }

            Style.sectionLabel("Runtime Override")
            Style.cardGroup {
                [
                    Style.valueRow(label: "Gateway Host", value: activeTenant.map { state.mobileTagServer($0.tagServer) }?.nilIfEmpty ?? "-", selectable: true),
                    Style.valueRow(label: "External Tenant ID", value: activeTenant?.tenantId.nilIfEmpty ?? "-", selectable: true),
                    Style.valueRow(label: "App ID", value: activeTenant?.appId.nilIfEmpty ?? "-", selectable: true),
                ]
            }

            Style.sectionLabel("Permissions")
            Style.cardGroup {
                [
                    Style.valueRow(label: "Fine Location", value: status.fine),
                    Style.valueRow(label: "Coarse Location", value: status.coarse),
                    Style.valueRow(label: "Background", value: status.background),
                ]
            }
            Style.buttonRow { [Style.primaryButton("Refresh") { refreshTick += 1 }] }
        }
        .id(refreshTick)
    }
}

enum LocationPermission {
    struct Status { let fine: String; let coarse: String; let background: String }

    static func status() -> Status {
        let manager = CLLocationManager()
        let authorization = manager.authorizationStatus
        let granted = authorization == .authorizedWhenInUse || authorization == .authorizedAlways
        let background = authorization == .authorizedAlways
        let accuracy = manager.accuracyAuthorization == .fullAccuracy
        return Status(
            fine: granted && accuracy ? "granted" : "denied",
            coarse: granted ? "granted" : "denied",
            background: background ? "granted" : "denied"
        )
    }

    static func requestWhenInUse(_ manager: CLLocationManager) {
        manager.requestWhenInUseAuthorization()
    }
}

struct LocationScreen: View {
    @EnvironmentObject var state: AppState
    private let manager = CLLocationManager()

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "location", title: "Location & Geofence")
            Style.divider
            Style.bodyText("Start or stop CI 360 location and geofence monitoring. iOS runtime location permission is required.")
            Style.buttonRow {
                [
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
                ]
            }
        }
    }
}

struct NotificationsScreen: View {
    @EnvironmentObject var state: AppState
    @State private var token = ""

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "notifications", title: "Notifications")
            Style.divider
            Style.bodyText("In-app and push message inbox. Paste an FCM token to register or unregister it with CI 360.")

            Style.sectionLabel("FCM Registration")
            Style.cardGroup { [Style.fieldRow(label: "FCM token", text: $token)] }
            Style.buttonRow {
                [
                    Style.primaryButton("Register token") {
                        let value = token.trimmingCharacters(in: .whitespaces)
                        guard !value.isEmpty else {
                            state.toast("FCM token required")
                            state.log("Notifications", "FCM token required", .error)
                            return
                        }
                        CI360SDK.registerForMobileMessages(token: value) { success in
                            state.toast(success ? "Token registered" : "Token registration failed")
                            state.log("Notifications", success ? "Token registered" : "Token registration failed", success ? .success : .error)
                        }
                    },
                    Style.dangerButton("Unregister token") {
                        CI360SDK.unregisterForMobileMessages { success in
                            state.toast(success ? "Token unregistered" : "Token unregistration failed")
                            state.log("Notifications", success ? "Token unregistered" : "Token unregistration failed", success ? .success : .error)
                        }
                    },
                ]
            }
            Style.buttonRow {
                [Style.primaryButton("Request notification permission") {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                        state.log("Notifications", granted ? "Notification permission granted" : "Notification permission denied", granted ? .success : .warning)
                    }
                }]
            }

            Style.divider
            Style.sectionLabel("Inbox (\(state.messageInbox.entries.count))")
            Style.buttonRow {
                [Style.dangerButton("Clear Inbox") {
                    state.messageInbox.clear()
                    state.toast("Inbox cleared")
                    state.log("Notifications", "Inbox cleared", .warning)
                }]
            }
            if state.messageInbox.entries.isEmpty {
                Style.cardGroup { [Style.cardRow(title: "No messages yet")] }
            } else {
                Style.cardGroup {
                    state.messageInbox.entries.map { entry in
                        Style.valueRow(label: "\(entry.kind.rawValue) \u{00B7} \(entry.status.rawValue)", value: entry.time + (entry.link.map { " \u{00B7} \($0)" } ?? ""))
                    }
                }
            }
        }
    }
}
