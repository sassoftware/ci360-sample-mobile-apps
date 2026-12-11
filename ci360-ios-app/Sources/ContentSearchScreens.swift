import SwiftUI
import UIKit
import WebKit

enum HostWindow {
    static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

/// Bridges SASIA_AdDelegate to Swift closures for both the interstitial and inline ad flows --
/// SwiftUI equivalent of Android's anonymous AdDelegate object.
final class AdCallbacks: NSObject, SASIA_AdDelegate {
    var onLoad: ((SASIA_AbstractAd) -> Void)?
    var onLoadDefault: ((SASIA_AbstractAd) -> Void)?
    var onFailLoad: ((SASIA_AbstractAd, String) -> Void)?
    var onWillBeginAction: ((SASIA_AbstractAd, String) -> Void)?

    func didLoad(_ ad: SASIA_AbstractAd) { onLoad?(ad) }
    func didLoadDefault(_ ad: SASIA_AbstractAd) { onLoadDefault?(ad) }
    func didFailLoad(_ ad: SASIA_AbstractAd, error: Error, failingUrl: String?) {
        onFailLoad?(ad, "\((error as NSError).code) \(error.localizedDescription) \(failingUrl ?? "")")
    }
    func willBeginAction(_ ad: SASIA_AbstractAd, url: String) -> Bool {
        onWillBeginAction?(ad, url)
        return true
    }
}

/// SASCollectorUIAdView (inline spot) wrapped for SwiftUI -- ports the Android app's inline
/// SASCollectorAd usage in contentScreen().
struct InlineSpotView: UIViewRepresentable {
    let spotId: String
    let onLog: (String, DebugLevel) -> Void

    func makeCoordinator() -> AdCallbacks {
        let callbacks = AdCallbacks()
        callbacks.onLoad = { _ in onLog("Inline spot loaded", .success) }
        callbacks.onLoadDefault = { _ in onLog("Inline default loaded", .warning) }
        callbacks.onFailLoad = { _, message in onLog("Inline load failed: \(message)", .error) }
        callbacks.onWillBeginAction = { _, url in onLog("Inline action: \(url)", .success) }
        return callbacks
    }

    func makeUIView(context: Context) -> SASCollectorUIAdView {
        let host = HostWindow.topViewController() ?? UIViewController()
        let view = SASCollectorUIAdView(for: host, withFrame: CGRect(x: 0, y: 0, width: 320, height: 220), withSpotId: spotId, withTags: nil)!
        view.delegate = context.coordinator
        view.load()
        return view
    }

    func updateUIView(_ uiView: SASCollectorUIAdView, context: Context) {}
}

struct ContentScreen: View {
    @EnvironmentObject var state: AppState
    @State private var interstitial: SASCollectorInterstitialAd?
    @State private var interstitialCallbacks: AdCallbacks?
    @State private var dataOnlyResponse = "No data loaded yet"

    var body: some View {
        let spots = state.spotStore.current

        return ScreenScroll {
            Style.screenHeader(iconId: "content", title: "Content")
            Style.divider

            Style.sectionLabel("Interstitial Spot: \(spots.contentInterstitial)")
            Style.buttonRow {
                [Style.primaryButton("Show Interstitial Content") {
                    let callbacks = AdCallbacks()
                    callbacks.onLoad = { ad in
                        state.log("Content", "Interstitial loaded", .success)
                        if let interstitialAd = ad as? SASCollectorInterstitialAd, let host = HostWindow.topViewController() {
                            interstitialAd.show(from: host)
                        }
                    }
                    callbacks.onLoadDefault = { _ in state.log("Content", "Interstitial default loaded", .warning) }
                    callbacks.onFailLoad = { _, message in state.log("Content", "Interstitial failed: \(message)", .error) }
                    interstitialCallbacks = callbacks
                    let ad = SASCollectorInterstitialAd(spotId: spots.contentInterstitial, withTags: nil)
                    ad?.delegate = callbacks
                    interstitial = ad
                    ad?.load()
                    state.log("Content", "Interstitial load requested", .debug)
                }]
            }

            Style.divider
            Style.sectionLabel("Inline Spot: \(spots.contentInline)")
            InlineSpotView(spotId: spots.contentInline) { message, level in state.log("Content", message, level) }
                .frame(height: 220)
                .padding(.horizontal, 24)
                .padding(.bottom, 20)

            Style.divider
            Style.sectionLabel("Data Only Spot: \(spots.contentDataOnly)")
            Style.cardGroup { [AnyView(Text(dataOnlyResponse).font(.system(size: 12)).textSelection(.enabled).padding(12).frame(maxWidth: .infinity, alignment: .leading))] }
            Style.buttonRow {
                [
                    Style.primaryButton("Load Data") {
                        CI360SDK.loadSpotData(spotId: spots.contentDataOnly) { data, error in
                            if let data {
                                dataOnlyResponse = data
                                CI360SDK.registerSpotViewable(spots.contentDataOnly)
                                state.log("Content", "registerSpotViewable() called", .success)
                            } else {
                                state.log("Content", error ?? "No content", .warning)
                            }
                        }
                    },
                    Style.dangerButton("Register Click") {
                        CI360SDK.registerSpotClicked(spots.contentDataOnly)
                        state.toast("Click registered")
                        state.log("Content", "registerSpotClicked() called", .success)
                    },
                ]
            }
        }
    }
}

struct SearchScreen: View {
    @EnvironmentObject var state: AppState
    @State private var jsonResponse = "No JSON loaded yet"
    @State private var htmlContent: String?

    var body: some View {
        let spots = state.spotStore.current

        return ScreenScroll {
            Style.screenHeader(iconId: "search", title: "Search")
            Style.divider

            Style.sectionLabel("JSON Spot: \(spots.searchJson)")
            Style.cardGroup { [AnyView(Text(jsonResponse).font(.system(size: 12)).textSelection(.enabled).padding(12).frame(maxWidth: .infinity, alignment: .leading))] }
            Style.buttonRow {
                [
                    Style.primaryButton("Load JSON Content") {
                        CI360SDK.loadSpotData(spotId: spots.searchJson) { data, error in
                            if let data {
                                jsonResponse = prettyJson(data)
                                CI360SDK.registerSpotViewable(spots.searchJson)
                                state.log("Search", "JSON spot rendered and viewable registered", .success)
                            } else {
                                state.log("Search", error ?? "No content", .warning)
                            }
                        }
                    },
                    Style.dangerButton("Register JSON Click") {
                        CI360SDK.registerSpotClicked(spots.searchJson)
                        state.toast("Click registered")
                        state.log("Search", "JSON click registered", .success)
                    },
                ]
            }

            Style.divider
            Style.sectionLabel("HTML Spot: \(spots.searchHtml)")
            Style.buttonRow {
                [
                    Style.primaryButton("Load HTML Content") {
                        CI360SDK.loadSpotData(spotId: spots.searchHtml) { data, error in
                            if let data {
                                htmlContent = looksLikeHtml(data) ? data : "<pre>\(data.htmlEscaped)</pre>"
                                CI360SDK.registerSpotViewable(spots.searchHtml)
                                state.log("Search", "HTML spot rendered and viewable registered", .success)
                            } else {
                                state.log("Search", error ?? "No content", .warning)
                            }
                        }
                    },
                    Style.dangerButton("Register HTML Click") {
                        CI360SDK.registerSpotClicked(spots.searchHtml)
                        state.toast("Click registered")
                        state.log("Search", "HTML click registered", .success)
                    },
                ]
            }
            HtmlView(html: htmlContent ?? "")
                .frame(height: 300)
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
        }
    }
}

struct HtmlView: UIViewRepresentable {
    let html: String

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.backgroundColor = .white
        return view
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        uiView.loadHTMLString(html, baseURL: nil)
    }
}

private extension String {
    var htmlEscaped: String {
        replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}
