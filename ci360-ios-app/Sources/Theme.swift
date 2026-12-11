import SwiftUI
import CoreText
import CoreGraphics

// Exact tokens ported from the Android app's colors.xml, itself read from the real app's
// runtime/active/config.json design.tokens.colors -- keep both platforms byte-identical.
extension Color {
    init(ci360Hex hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }

    static let ci360Primary = Color(ci360Hex: "#0378CD")
    static let ci360Secondary = Color(ci360Hex: "#14AAF5")
    static let ci360Background = Color(ci360Hex: "#F4F7FA")
    static let ci360Surface = Color(ci360Hex: "#FFFFFF")
    static let ci360Border = Color(ci360Hex: "#D7DEE8")
    static let ci360Text = Color(ci360Hex: "#333333")
    static let ci360Muted = Color(ci360Hex: "#666666")
    static let ci360Light = Color(ci360Hex: "#999999")
    static let ci360Amber = Color(ci360Hex: "#F59E0B")
    static let ci360AmberBg = Color(ci360Hex: "#FDF1D9")
    static let ci360Danger = Color(ci360Hex: "#DC3545")
    static let ci360Green = Color(ci360Hex: "#10B981")
    static let ci360Purple = Color(ci360Hex: "#7B61FF")
}

enum Theme {
    /// Resolves a manifest color token (shared/design/tokens.json names) to a Color -- mirrors
    /// Style.kt's tokenColor().
    static func color(for token: String) -> Color {
        switch token {
        case "amber": return .ci360Amber
        case "muted": return .ci360Muted
        case "light": return .ci360Light
        case "secondary": return .ci360Secondary
        case "danger": return .ci360Danger
        case "green": return .ci360Green
        case "purple": return .ci360Purple
        default: return .ci360Primary
        }
    }
}

/// Registers the same Material Icons font the Android app bundles (res/font/material_icons_regular.otf)
/// so icon glyphs are pixel-identical across both platforms, not a SF Symbols approximation.
enum IconFont {
    static let name: String = {
        guard let url = Bundle.main.url(forResource: "material_icons_regular", withExtension: "otf"),
              let provider = CGDataProvider(url: url as CFURL),
              let font = CGFont(provider) else { return "MaterialIcons-Regular" }
        var error: Unmanaged<CFError>?
        CTFontManagerRegisterGraphicsFont(font, &error)
        return (font.postScriptName as String?) ?? "MaterialIcons-Regular"
    }()
}
