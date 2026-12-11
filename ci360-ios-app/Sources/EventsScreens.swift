import SwiftUI

/// Events hub -- Custom Event, newPage Event, and Product View: Cart Event are three equally-
/// modular sub-screens grouped under one Home row. Ports Android's eventsScreen().
struct EventsHubScreen: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "events", title: "Events")
            Style.divider
            Style.sectionLabel("Events")
            Style.cardGroup {
                [
                    Style.cardRow(title: "Custom Event", subtitle: "Send a named app event with attributes", navigable: true, iconId: "events") {
                        state.homePath.append(.customEvent)
                    },
                    Style.cardRow(title: "newPage Event", subtitle: "Track a page view by URI", navigable: true, iconId: "events") {
                        state.homePath.append(.newPageEvent)
                    },
                    Style.cardRow(title: "Product View: Cart Event", subtitle: "Send a product view or cart event", navigable: true, iconId: "events") {
                        state.homePath.append(.productViewCartEvent)
                    },
                ]
            }
        }
    }
}

struct CustomEventScreen: View {
    @EnvironmentObject var state: AppState
    @State private var eventName = "test"
    @State private var attributes = "{}"

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "events", title: "Custom Event")
            Style.divider
            Style.sectionLabel("Custom Event")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Event Name", text: $eventName),
                    Style.fieldRow(label: "Attributes (JSON)", text: $attributes),
                ]
            }
            Style.buttonRow {
                [Style.primaryButton("Send Event") {
                    let name = eventName.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else {
                        state.toast("Event name required")
                        state.log("Events", "Event name required", .error)
                        return
                    }
                    guard let parsed = jsonToStringMap(attributes.isEmpty ? "{}" : attributes) else {
                        state.toast("Invalid attributes JSON")
                        state.log("Events", "Invalid attributes JSON", .error)
                        return
                    }
                    CI360SDK.addAppEvent(name: name, attributes: parsed)
                    state.toast("Sent event: \(name)")
                    state.log("Events", "Sent event: \(name)", .success)
                }]
            }
        }
    }
}

struct NewPageEventScreen: View {
    @EnvironmentObject var state: AppState
    @State private var uri = "/"

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "events", title: "newPage Event")
            Style.divider
            Style.sectionLabel("newPage Event")
            Style.cardGroup { [Style.fieldRow(label: "URI", text: $uri)] }
            Style.buttonRow {
                [Style.primaryButton("Track Page") {
                    let value = uri.trimmingCharacters(in: .whitespaces)
                    let page = value.isEmpty ? "/" : value
                    CI360SDK.newPage(page)
                    state.toast("Tracked page: \(page)")
                    state.log("Events", "Tracked page: \(page)", .success)
                }]
            }
        }
    }
}

/// Product View: Cart Event -- a plain addAppEvent() alongside a SASCollectorEvent +
/// addCartItem() cart send, matching the two-section descriptor screen.
struct ProductViewCartEventScreen: View {
    @EnvironmentObject var state: AppState
    @State private var productViewName = "product_view"
    @State private var productAttributes = "{}"
    @State private var cartEventName = "product_view"
    @State private var cartItem = "{\"productId\":\"probe-001\",\"productName\":\"Probe\",\"unitPrice\":\"10.00\",\"quantity\":\"1\"}"

    var body: some View {
        ScreenScroll {
            Style.screenHeader(iconId: "events", title: "Product View: Cart Event")
            Style.divider

            Style.sectionLabel("Product View")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Event Name", text: $productViewName),
                    Style.fieldRow(label: "Product Attributes (JSON)", text: $productAttributes),
                ]
            }
            Style.buttonRow {
                [Style.primaryButton("Send Product View Event") {
                    let name = productViewName.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else {
                        state.toast("Event name required")
                        state.log("Product View", "Event name required", .error)
                        return
                    }
                    guard let parsed = jsonToStringMap(productAttributes.isEmpty ? "{}" : productAttributes) else {
                        state.toast("Invalid attributes JSON")
                        state.log("Product View", "Invalid attributes JSON", .error)
                        return
                    }
                    CI360SDK.addAppEvent(name: name, attributes: parsed)
                    state.toast("Sent product view event: \(name)")
                    state.log("Product View", "Sent product view event: \(name)", .success)
                }]
            }

            Style.divider
            Style.sectionLabel("Cart Item")
            Style.cardGroup {
                [
                    Style.fieldRow(label: "Event Name", text: $cartEventName),
                    Style.fieldRow(label: "Cart Item (JSON)", text: $cartItem),
                ]
            }
            Style.buttonRow {
                [Style.primaryButton("Send Cart Event") {
                    let name = cartEventName.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else {
                        state.toast("Event name required")
                        state.log("Cart Event", "Event name required", .error)
                        return
                    }
                    guard let parsed = jsonToStringMap(cartItem.isEmpty ? "{}" : cartItem) else {
                        state.toast("Invalid cart item JSON")
                        state.log("Cart Event", "Invalid cart item JSON", .error)
                        return
                    }
                    guard !parsed.isEmpty else {
                        state.toast("Cart item must contain at least one field")
                        state.log("Cart Event", "Cart item must contain at least one field", .error)
                        return
                    }
                    CI360SDK.addCartEvent(name: name, cartItem: parsed)
                    state.toast("Sent cart event: \(name)")
                    state.log("Cart Event", "Sent cart event: \(name)", .success)
                }]
            }
        }
    }
}
