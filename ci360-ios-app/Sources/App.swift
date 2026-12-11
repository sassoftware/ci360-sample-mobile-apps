import SwiftUI
import UserNotifications

@main
struct CI360SimpleApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .onAppear {
                    CI360SDK.prepare()
                    state.startWatching()
                    appDelegate.appState = state
                    if state.enabledModules.contains("notifications") {
                        appDelegate.configureMobileMessaging()
                    }
                }
        }
    }
}

/// Registers CI 360's push/in-app message delegate -- ports Android's configureMobileMessaging(),
/// called once at launch when the "notifications" module is enabled, independent of whether the
/// SDK is initialized yet.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, SASMobileMessagingDelegate2 {
    weak var appState: AppState?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func configureMobileMessaging() {
        CI360SDK.setAllowForegroundPushNotifications(true)
        CI360SDK.setMobileMessagingDelegate(self)
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        appState?.log("Notifications", "APNs device token registered", .success)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        appState?.log("Notifications", "Registration unavailable: \(error.localizedDescription)", .error)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        appState?.log("Notifications", "Foreground push delivered", .info)
        completionHandler([.banner, .sound])
    }

    // MARK: SASMobileMessagingDelegate2

    func messageDismissed() {
        DispatchQueue.main.async {
            self.appState?.messageInbox.add(.inApp, .dismissed)
            self.appState?.log("Notifications", "In-app message dismissed", .info)
        }
    }

    func action(withLink link: String, type: SASMobileMessageType) {
        DispatchQueue.main.async {
            let kind: MessageKind = type == .pushNotification ? .push : .inApp
            self.appState?.messageInbox.add(kind, .action, link: link)
            self.appState?.log("Notifications", "Message action received: \(link)", .success)
        }
    }
}
