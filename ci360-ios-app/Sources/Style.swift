import SwiftUI

/// Hand-built SwiftUI views matching the Android app's Style.kt card/section look exactly --
/// same colors, same padding/corner-radius/font-size constants -- so the two apps read as one
/// design, not two different apps.
enum Style {

    // MARK: Screen header -- the big icon-box + bold title row every screen starts with.
    static func screenHeader(iconId: String, title: String) -> some View {
        HStack(spacing: 0) {
            IconGlyph(id: iconId, size: 22, color: .ci360Primary)
                .frame(width: 48, height: 48)
                .background(Color(ci360Hex: "#E3F0FB"))
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.ci360Text)
                .padding(.leading, 16)
            Spacer(minLength: 0)
        }
        .padding(EdgeInsets(top: 24, leading: 24, bottom: 20, trailing: 24))
    }

    static var divider: some View {
        Rectangle()
            .fill(Color.ci360Border)
            .frame(height: 1)
            .padding(.leading, 24)
            .padding(.trailing, 24)
            .padding(.bottom, 16)
    }

    /// Small gray uppercase label above a card group, e.g. "SDK CONTROL".
    static func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .bold))
            .tracking(0.6)
            .foregroundColor(.ci360Muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 24)
            .padding(.trailing, 24)
            .padding(.bottom, 8)
    }

    /// A rounded, bordered card that groups one or more rows with dividers between them.
    static func cardGroup(_ rows: () -> [AnyView]) -> some View {
        let items = rows()
        return VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, row in
                if index > 0 {
                    Rectangle().fill(Color.ci360Border).frame(height: 1)
                }
                row
            }
        }
        .background(Color.ci360Surface)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.ci360Border, lineWidth: 1))
        .cornerRadius(12)
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
    }

    /// One row inside a card: icon box, title + subtitle, optional chevron, optional tap.
    static func cardRow(
        title: String,
        subtitle: String? = nil,
        navigable: Bool = false,
        iconId: String? = nil,
        onClick: (() -> Void)? = nil
    ) -> AnyView {
        AnyView(
            HStack(spacing: 0) {
                if let iconId {
                    let token = Ci360Icons.colorToken(iconId)
                    let color = Theme.color(for: token)
                    IconGlyph(id: iconId, size: 18, color: color)
                        .frame(width: 40, height: 40)
                        .background(color.opacity(31.0 / 255.0))
                        .cornerRadius(10)
                        .padding(.trailing, 16)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.ci360Text)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 13))
                            .foregroundColor(.ci360Muted)
                    }
                }
                Spacer(minLength: 8)
                if navigable {
                    Text("\u{203A}")
                        .font(.system(size: 20))
                        .foregroundColor(.ci360Light)
                }
            }
            .padding(16)
            .contentShape(Rectangle())
            .onTapGesture { onClick?() }
        )
    }

    /// A plain paragraph of body text, e.g. an explanation above a form or button.
    static func bodyText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundColor(.ci360Muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
    }

    /// A label/value row, e.g. Info's "Application  CI 360 Sample Mobile App".
    static func valueRow(label: String, value: String, selectable: Bool = false) -> AnyView {
        let valueText = Text(value)
            .font(.system(size: 15))
            .foregroundColor(.ci360Text)
            .multilineTextAlignment(.trailing)
        return AnyView(
            HStack(alignment: .top, spacing: 8) {
                Text(label)
                    .font(.system(size: 15))
                    .foregroundColor(.ci360Muted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                if selectable {
                    valueText.textSelection(.enabled)
                } else {
                    valueText
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        )
    }

    /// An outlined text field with a label above it, inside a card row.
    static func fieldRow(label: String, text: Binding<String>) -> AnyView {
        AnyView(
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.system(size: 13))
                    .foregroundColor(.ci360Muted)
                TextField("", text: text)
                    .font(.system(size: 16))
                    .foregroundColor(.ci360Text)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                Rectangle().fill(Color.ci360Border).frame(height: 1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        )
    }

    private static func button(label: String, background: Color, foreground: Color, onClick: @escaping () -> Void) -> AnyView {
        AnyView(
            Button(action: onClick) {
                Text(label)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(foreground)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .background(background)
            .cornerRadius(8)
        )
    }

    static func primaryButton(_ label: String, onClick: @escaping () -> Void) -> AnyView {
        button(label: label, background: .ci360Primary, foreground: .white, onClick: onClick)
    }

    static func dangerButton(_ label: String, onClick: @escaping () -> Void) -> AnyView {
        button(label: label, background: .ci360Danger, foreground: .white, onClick: onClick)
    }

    /// Buttons side by side with a gap, e.g. Save / Clear.
    static func buttonRow(_ buttons: () -> [AnyView]) -> some View {
        HStack(spacing: 12) {
            ForEach(Array(buttons().enumerated()), id: \.offset) { _, button in
                button
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
    }

    /// One row of the Debug Log's Timestamp/Type/Function/Actual Code table.
    static func debugTableRow(
        timestamp: String,
        type: String,
        source: String,
        code: String,
        header: Bool = false,
        typeColor: Color? = nil,
        onClick: (() -> Void)? = nil
    ) -> some View {
        let textColor = Color.ci360Text
        return HStack(spacing: 0) {
            Text(timestamp).frame(width: 64, alignment: .leading)
            Text(type).frame(width: 56, alignment: .leading)
                .foregroundColor(header ? textColor : (typeColor ?? textColor))
            Text(source).frame(width: 76, alignment: .leading)
            Text(code).frame(maxWidth: .infinity, alignment: .leading).lineLimit(1).truncationMode(.tail)
        }
        .font(.system(size: 11, weight: header ? .bold : .regular))
        .foregroundColor(textColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(header ? Color(ci360Hex: "#F1F1F1") : Color.white)
        .contentShape(Rectangle())
        .onTapGesture { onClick?() }
    }

    /// A small pill button used for the Debug Log's ALL/Clear/level filter chips.
    static func filterChip(_ label: String, active: Bool, danger: Bool = false, onClick: @escaping () -> Void) -> some View {
        let color: Color = danger ? .ci360Danger : (active ? .ci360Primary : .ci360Muted)
        return Button(action: onClick) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(color)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(color, lineWidth: 1))
        }
    }
}

/// A vertically-scrolling column with the app's background color -- SwiftUI equivalent of
/// Android's scrollableColumn() ScrollView+LinearLayout pair.
struct ScreenScroll<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0, content: content)
        }
        .background(Color.ci360Background.ignoresSafeArea())
    }
}
