import SwiftUI

/// Timestamp/Type/Function/Actual Code table of recent SDK/app activity, filterable by level.
/// Ports Android's debugLogScreen().
struct DebugLogScreen: View {
    @EnvironmentObject var state: AppState
    @State private var selectedLevels = Set(DebugLevel.allCases)
    @State private var detail: DebugEntry?

    var body: some View {
        let entries = state.debugLog.snapshot(levels: selectedLevels)

        return ScreenScroll {
            Style.screenHeader(iconId: "debug", title: "Debug Log")
            Style.divider

            HStack {
                Style.filterChip("ALL", active: selectedLevels.count == DebugLevel.allCases.count) {
                    selectedLevels = selectedLevels.count == DebugLevel.allCases.count ? [] : Set(DebugLevel.allCases)
                }
                .frame(width: 56)
                Spacer()
                Style.filterChip("Clear", active: false, danger: true) {
                    state.debugLog.clear()
                }
                .frame(width: 62)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)

            HStack(spacing: 4) {
                ForEach(DebugLevel.allCases, id: \.self) { level in
                    Style.filterChip(level.rawValue, active: selectedLevels.contains(level)) {
                        if selectedLevels.contains(level) { selectedLevels.remove(level) } else { selectedLevels.insert(level) }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)

            Style.debugTableRow(timestamp: "Timestamp", type: "Type", source: "Function", code: "Actual Code", header: true)
                .padding(.horizontal, 24)

            if entries.isEmpty {
                let message = !state.debugLog.entries.isEmpty && selectedLevels.isEmpty
                    ? "No filters selected. Tap ALL to show log entries."
                    : "No log entries yet."
                Text(message)
                    .font(.system(size: 13))
                    .foregroundColor(.ci360Muted)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 24)
                    .padding(.horizontal, 12)
            } else {
                ForEach(entries) { entry in
                    Style.debugTableRow(
                        timestamp: entry.time,
                        type: entry.level.rawValue.lowercased(),
                        source: entry.source,
                        code: entry.message,
                        typeColor: color(for: entry.level)
                    ) {
                        detail = entry
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
        .alert(item: $detail) { entry in
            Alert(
                title: Text("\(entry.source) | \(entry.level.rawValue.lowercased())"),
                message: Text(entry.message),
                dismissButton: .default(Text("Close"))
            )
        }
    }

    private func color(for level: DebugLevel) -> Color {
        switch level {
        case .success: return .ci360Green
        case .warning: return .ci360Amber
        case .error: return .ci360Danger
        case .info, .debug: return .ci360Primary
        }
    }
}
