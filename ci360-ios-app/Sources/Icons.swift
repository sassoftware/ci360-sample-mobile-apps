import SwiftUI

/// The exact codepoints the reference app uses for these icons in its own Material Icons font
/// (shared/design/icons.json's "kotlinCodepoint" values) -- ported byte-for-byte from the
/// Android app's Ci360Icons.kt so both platforms render pixel-identical glyphs.
enum Ci360Icons {
    private static let codepoints: [String: Int] = [
        "home": 61703,
        "info": 58173,
        "settings": 62318,
        "config": 983640,
        "initialize": 61503,
        "disable": 61058,
        "resetDeviceId": 62086,
        "events": 58783,
        "debug": 63581,
        "profile": 58519,
        "notifications": 57685,
        "content": 61056,
        "search": 62283,
        "diagnostics": 984629,
        "location": 61843,
        "detachIdentity": 63627,
        "detachReinitialize": 62998,
        "newSession": 62293,
        "spotDefinitions": 62291,
        "serverEvents": 61284,
        "serverContent": 61280,
    ]

    /// Per-icon color token, matching the reference app's shared/features/manifest.json "color" field.
    private static let colorTokens: [String: String] = [
        "initialize": "amber",
        "events": "amber",
        "disable": "light",
        "resetDeviceId": "primary",
        "config": "muted",
        "debug": "muted",
        "profile": "primary",
        "notifications": "secondary",
        "content": "purple",
        "search": "green",
        "diagnostics": "primary",
        "location": "green",
        "detachIdentity": "amber",
        "detachReinitialize": "danger",
        "newSession": "secondary",
        "spotDefinitions": "green",
        "serverEvents": "secondary",
        "serverContent": "purple",
    ]

    static func glyph(_ id: String) -> String {
        guard let codepoint = codepoints[id], let scalar = Unicode.Scalar(codepoint) else {
            preconditionFailure("Unknown icon id: \(id)")
        }
        return String(Character(scalar))
    }

    static func colorToken(_ id: String) -> String { colorTokens[id] ?? "primary" }
}

/// A single glyph rendered from the bundled Material Icons font -- SwiftUI equivalent of
/// Style.kt's iconGlyph().
struct IconGlyph: View {
    let id: String
    var size: CGFloat
    var color: Color

    var body: some View {
        Text(Ci360Icons.glyph(id))
            .font(.custom(IconFont.name, size: size))
            .foregroundColor(color)
    }
}
