import SwiftUI

struct ServerEventsScreen: View {
    @EnvironmentObject var state: AppState
    @State private var host = ""
    @State private var tenantId = ""
    @State private var token = ""
    @State private var visitorId = ""
    @State private var uri = "/"
    @State private var response = "No response yet"

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "serverEvents", title: "Server-Side APIs")
            Style.divider
            Style.bodyText("Send a visitor load event through the CI 360 server-side gateway.")

            Style.cardGroup {
                [
                    Style.fieldRow(label: "Gateway Host", text: $host),
                    Style.fieldRow(label: "External Tenant ID", text: $tenantId),
                    Style.fieldRow(label: "Bearer Token", text: $token),
                ]
            }

            Style.sectionLabel("Visitor Load Event")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Visitor ID", text: $visitorId),
                    Style.fieldRow(label: "URI", text: $uri),
                ]
            }

            Style.buttonRow {
                [Style.primaryButton("Send Visitor Event") {
                    let config = ServerConfig(gatewayHost: host, externalTenantId: tenantId, bearerToken: token)
                    let visitor = visitorId.trimmingCharacters(in: .whitespaces)
                    if let error = ServerSideContract.validate(config) {
                        state.toast(error)
                        state.log("Server-Side APIs", error, .error)
                        return
                    }
                    guard !visitor.isEmpty else {
                        state.toast("Visitor ID is required")
                        state.log("Server-Side APIs", "Visitor ID is required", .error)
                        return
                    }
                    let appId = state.tenantStore.current?.appId ?? ""
                    let requestUri = uri.trimmingCharacters(in: .whitespaces).isEmpty ? "/" : uri
                    DispatchQueue.global(qos: .userInitiated).async {
                        do {
                            let result = try state.serverSideClient.sendVisitorEvent(config: config, visitorId: visitor, uri: requestUri, appId: appId)
                            DispatchQueue.main.async {
                                response = "HTTP \(result.status)\n\(result.body)"
                                state.toast("Server responded: \(result.status)")
                                state.log("Server-Side APIs", "Visitor event succeeded: HTTP \(result.status)", .success)
                            }
                        } catch {
                            DispatchQueue.main.async {
                                response = "Error: \(error.localizedDescription)"
                                state.toast("Server request failed: \(error.localizedDescription)")
                                state.log("Server-Side APIs", "Visitor event failed: \(error.localizedDescription)", .error)
                            }
                        }
                    }
                }]
            }
            Style.sectionLabel("Response")
            Style.cardGroup { [AnyView(Text(response).font(.system(size: 12)).textSelection(.enabled).padding(12).frame(maxWidth: .infinity, alignment: .leading))] }
        }
        .onAppear {
            let tenant = state.tenantStore.current
            host = tenant.map { state.mobileTagServer($0.tagServer) }.map { $0.hasSuffix("/t/mobile") ? String($0.dropLast("/t/mobile".count)) : $0 } ?? ""
            tenantId = tenant?.tenantId ?? ""
        }
    }
}

struct ServerContentScreen: View {
    @EnvironmentObject var state: AppState
    @State private var host = ""
    @State private var tenantId = ""
    @State private var token = ""
    @State private var identityType = "_ci360_id"
    @State private var identityValue = ""
    @State private var response = "No response yet"

    var body: some View {
        let spots = state.spotStore.current

        return ScreenScroll {
            Style.screenHeader(iconId: "serverContent", title: "Server-Side Content")
            Style.divider
            Style.bodyText("Fetch personalized content through the CI 360 server-side gateway.")

            Style.cardGroup {
                [
                    Style.fieldRow(label: "Gateway Host", text: $host),
                    Style.fieldRow(label: "External Tenant ID", text: $tenantId),
                    Style.fieldRow(label: "Bearer Token", text: $token),
                ]
            }

            Style.sectionLabel("Spot Content: \(spots.serverSideContent)")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Identity Type", text: $identityType),
                    Style.fieldRow(label: "Identity Value", text: $identityValue),
                ]
            }

            Style.buttonRow {
                [
                    Style.primaryButton("Fetch Content") {
                        let config = ServerConfig(gatewayHost: host, externalTenantId: tenantId, bearerToken: token)
                        let idValue = identityValue.trimmingCharacters(in: .whitespaces)
                        if let error = ServerSideContract.validate(config) {
                            state.toast(error)
                            state.log("Server-Side Content", error, .error)
                            return
                        }
                        guard !idValue.isEmpty else {
                            state.toast("Identity Value is required")
                            state.log("Server-Side Content", "Identity Value is required", .error)
                            return
                        }
                        DispatchQueue.global(qos: .userInitiated).async {
                            do {
                                let result = try state.serverSideClient.fetchContent(config: config, idType: identityType, idValue: idValue, spotKey: spots.serverSideContent)
                                DispatchQueue.main.async {
                                    response = "HTTP \(result.status)\n\(result.body)"
                                    state.toast("Server responded: \(result.status)")
                                    state.log("Server-Side Content", "Fetch succeeded: HTTP \(result.status)", .success)
                                }
                            } catch {
                                DispatchQueue.main.async {
                                    response = "Error: \(error.localizedDescription)"
                                    state.toast("Fetch failed: \(error.localizedDescription)")
                                    state.log("Server-Side Content", "Fetch failed: \(error.localizedDescription)", .error)
                                }
                            }
                        }
                    },
                    Style.dangerButton("Register Click") {
                        CI360SDK.registerSpotClicked(spots.serverSideContent)
                        state.toast("Click registered")
                        state.log("Server-Side Content", "registerSpotClicked() called", .success)
                    },
                ]
            }
            Style.sectionLabel("Response")
            Style.cardGroup { [AnyView(Text(response).font(.system(size: 12)).textSelection(.enabled).padding(12).frame(maxWidth: .infinity, alignment: .leading))] }
        }
        .onAppear {
            let tenant = state.tenantStore.current
            host = tenant.map { state.mobileTagServer($0.tagServer) }.map { $0.hasSuffix("/t/mobile") ? String($0.dropLast("/t/mobile".count)) : $0 } ?? ""
            tenantId = tenant?.tenantId ?? ""
            identityValue = CI360SDK.value { CI360SDK.ci360Id() }
        }
    }
}
