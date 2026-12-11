import SwiftUI

/// Detach Identity and Detach & Re-Initialize share one screen -- ports Android's
/// detachIdentityScreen(reinitialize).
struct DetachIdentityScreen: View {
    @EnvironmentObject var state: AppState
    let reinitialize: Bool

    private var title: String { reinitialize ? "Detach & Re-Initialize" : "Detach Identity" }
    private var iconId: String { reinitialize ? "detachReinitialize" : "detachIdentity" }

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: iconId, title: title)
            Style.divider
            Style.bodyText("\(title) clears the current CI 360 identity on this device.")
            Style.buttonRow {
                [Style.primaryButton(title) {
                    CI360SDK.detachIdentity(reinitialize: reinitialize) { success in
                        DispatchQueue.main.async {
                            let message = "\(title) \(success ? "succeeded" : "failed")"
                            state.toast(message)
                            state.log("CI 360", message, success ? .success : .error)
                        }
                    }
                }]
            }
        }
    }
}

struct ProfileScreen: View {
    @EnvironmentObject var state: AppState
    @State private var identityType = "customer_id"
    @State private var identityValue = ""

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "profile", title: "Profile")
            Style.divider
            Style.bodyText("Associate a known identity with the current CI 360 visitor.")

            Style.sectionLabel("Identity")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Identity type", text: $identityType),
                    Style.fieldRow(label: "Identity value", text: $identityValue),
                ]
            }
            Style.buttonRow {
                [Style.primaryButton("Identify visitor") {
                    let type = identityType.trimmingCharacters(in: .whitespaces)
                    let value = identityValue.trimmingCharacters(in: .whitespaces)
                    guard !type.isEmpty, !value.isEmpty else {
                        state.toast("Identity type and value are required")
                        state.log("Profile", "Identity type and value are required", .error)
                        return
                    }
                    CI360SDK.identify(type: type, value: value) { success, message in
                        DispatchQueue.main.async {
                            let logMessage = "Identity \(success ? "succeeded" : "failed"): \(type)" + (message.map { " (\($0))" } ?? "")
                            state.toast(logMessage)
                            state.log("Profile", logMessage, success ? .success : .error)
                        }
                    }
                }]
            }

            Style.divider
            Style.sectionLabel("Identifiers")
            Style.cardGroup {
                [
                    Style.valueRow(label: "Device ID", value: CI360SDK.value { CI360SDK.deviceID() }, selectable: true),
                    Style.valueRow(label: "CI 360 ID", value: CI360SDK.value { CI360SDK.ci360Id() }, selectable: true),
                ]
            }
        }
    }
}

struct SpotDefinitionsScreen: View {
    @EnvironmentObject var state: AppState
    @State private var inline = ""
    @State private var interstitial = ""
    @State private var dataOnly = ""
    @State private var searchJson = ""
    @State private var searchHtml = ""
    @State private var serverSideContent = ""

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "spotDefinitions", title: "Spot Definitions")
            Style.divider
            Style.bodyText("Spot IDs used by Content, Search, and Server-Side Content.")

            Style.sectionLabel("Content")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Inline Spot", text: $inline),
                    Style.fieldRow(label: "Interstitial Spot", text: $interstitial),
                    Style.fieldRow(label: "Data Only Spot", text: $dataOnly),
                ]
            }
            Style.sectionLabel("Search")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "JSON Spot", text: $searchJson),
                    Style.fieldRow(label: "HTML Spot", text: $searchHtml),
                ]
            }
            Style.sectionLabel("Server-Side APIs")
            Style.cardGroup { [Style.fieldRow(label: "Spot Content", text: $serverSideContent)] }

            Style.buttonRow {
                [
                    Style.primaryButton("Save") {
                        let fields = [inline, interstitial, dataOnly, searchJson, searchHtml, serverSideContent]
                        if fields.contains(where: { $0.trimmingCharacters(in: .whitespaces).isEmpty }) {
                            state.toast("All spot IDs are required")
                            state.log("Spot Definitions", "All spot IDs are required", .error)
                            return
                        }
                        state.spotStore.save(SpotSettings(contentInline: inline, contentInterstitial: interstitial, contentDataOnly: dataOnly, searchJson: searchJson, searchHtml: searchHtml, serverSideContent: serverSideContent))
                        state.toast("Spot definitions saved")
                        state.log("Spot Definitions", "Spot definitions saved", .success)
                    },
                    Style.dangerButton("Reset Defaults") {
                        state.spotStore.reset()
                        loadFromStore()
                        state.toast("Spot definitions reset")
                        state.log("Spot Definitions", "Spot definitions reset", .warning)
                    },
                ]
            }
        }
        .onAppear(perform: loadFromStore)
    }

    private func loadFromStore() {
        let current = state.spotStore.current
        inline = current.contentInline
        interstitial = current.contentInterstitial
        dataOnly = current.contentDataOnly
        searchJson = current.searchJson
        searchHtml = current.searchHtml
        serverSideContent = current.serverSideContent
    }
}
