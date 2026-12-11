import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'shell.dart';
import 'stores.dart';
import 'style.dart';
import 'theme.dart';

class DebugLogScreen extends StatefulWidget {
  const DebugLogScreen({super.key});
  @override
  State<DebugLogScreen> createState() => _DebugLogScreenState();
}

class _DebugLogScreenState extends State<DebugLogScreen> {
  Set<DebugLevel> selectedLevels = Set.from(DebugLevel.values);

  Color _colorFor(DebugLevel level) {
    switch (level) {
      case DebugLevel.success:
        return Ci360Colors.green;
      case DebugLevel.warning:
        return Ci360Colors.amber;
      case DebugLevel.error:
        return Ci360Colors.danger;
      case DebugLevel.info:
      case DebugLevel.debug:
        return Ci360Colors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final entries = state.debugLog.snapshot(selectedLevels);

    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'debug', title: 'Debug Log'),
      Style.divider,
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Style.filterChip(
                label: 'ALL',
                active: selectedLevels.length == DebugLevel.values.length,
                onTap: () => setState(() {
                  selectedLevels = selectedLevels.length == DebugLevel.values.length ? {} : Set.from(DebugLevel.values);
                }),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 62,
              child: Style.filterChip(label: 'Clear', active: false, danger: true, onTap: () => state.debugLog.clear()),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
        child: Row(
          children: DebugLevel.values.map((level) {
            final active = selectedLevels.contains(level);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Style.filterChip(
                  label: level.name,
                  active: active,
                  onTap: () => setState(() => active ? selectedLevels.remove(level) : selectedLevels.add(level)),
                ),
              ),
            );
          }).toList(),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Style.debugTableRow(timestamp: 'Timestamp', type: 'Type', source: 'Function', code: 'Actual Code', header: true),
      ),
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          child: Center(
            child: Text(
              state.debugLog.entries.isNotEmpty && selectedLevels.isEmpty ? 'No filters selected. Tap ALL to show log entries.' : 'No log entries yet.',
              style: const TextStyle(fontSize: 13, color: Ci360Colors.muted),
            ),
          ),
        )
      else
        ...entries.map((entry) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Style.debugTableRow(
                timestamp: entry.time,
                type: entry.level.name,
                source: entry.source,
                code: entry.message,
                typeColor: _colorFor(entry.level),
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: Text('${entry.source} | ${entry.level.name}'),
                    content: SingleChildScrollView(child: Text(entry.message)),
                    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
                  ),
                ),
              ),
            )),
    ]));
  }
}
