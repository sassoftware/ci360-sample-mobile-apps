import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'module_config.dart';
import 'server_side.dart';
import 'stores.dart';

/// Central app state -- owns the module-enable set (live-polled from modules.json, same ~1s
/// cadence as Android/iOS) plus the shared stores and the toast overlay. SwiftUI/Compose-style
/// reactivity here: any widget listening via AnimatedBuilder/Consumer rebuilds automatically
/// when `enabledModules` changes -- no manual refresh needed.
class AppState extends ChangeNotifier {
  Set<String> enabledModules = ModuleConfig.all.toSet();
  String? toastMessage;
  String selectedTab = 'home';

  void setSelectedTab(String tab) {
    selectedTab = tab;
    notifyListeners();
  }

  final DebugLogStore debugLog = DebugLogStore();
  final TenantConfigStore tenantStore = TenantConfigStore();
  final SpotSettingsStore spotStore = SpotSettingsStore();
  final MessageInboxStore messageInbox = MessageInboxStore();
  final ServerSideClient serverSideClient = ServerSideClient();

  Timer? _timer;
  DateTime? _lastModified;

  Future<void> init() async {
    await tenantStore.load();
    await spotStore.load();
    enabledModules = await ModuleConfig.enabled();
    notifyListeners();
    debugLog.addListener(notifyListeners);
    messageInbox.addListener(notifyListeners);
    tenantStore.addListener(notifyListeners);
    spotStore.addListener(notifyListeners);
    _startWatching();
  }

  void _startWatching() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _poll());
  }

  Future<void> _poll() async {
    try {
      final file = await ModuleConfig.modulesFile();
      if (!await file.exists()) return;
      final modified = await file.lastModified();
      if (modified != _lastModified) {
        _lastModified = modified;
        final fresh = await ModuleConfig.enabled();
        if (fresh.difference(enabledModules).isNotEmpty || enabledModules.difference(fresh).isNotEmpty) {
          enabledModules = fresh;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void toast(String message) {
    debugPrint('CI360Simple: $message');
    toastMessage = message;
    notifyListeners();
    final shown = message;
    Future.delayed(const Duration(seconds: 2), () {
      if (toastMessage == shown) {
        toastMessage = null;
        notifyListeners();
      }
    });
  }

  void log(String source, String message, [DebugLevel level = DebugLevel.info]) {
    debugLog.add(source, message, level);
  }

  /// The SDK wants the /t/mobile suffix; the stored value stays the plain base URL.
  String mobileTagServer(String value) {
    var base = value.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    base = base.replaceAll(RegExp(r'(?:/t/mobile)+$', caseSensitive: false), '');
    if (base.isNotEmpty && !RegExp(r'^https?://', caseSensitive: false).hasMatch(base)) {
      base = 'https://$base';
    }
    return base.isEmpty ? base : '$base/t/mobile';
  }
}

Map<String, String>? jsonToStringMap(String source) {
  try {
    final trimmed = source.trim().isEmpty ? '{}' : source;
    final parsed = jsonDecode(trimmed) as Map<String, dynamic>;
    return parsed.map((key, value) => MapEntry(key, value is String ? value : jsonEncode(value)));
  } catch (_) {
    return null;
  }
}

String prettyJson(String value) {
  final trimmed = value.trim();
  if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) return value;
  try {
    final decoded = jsonDecode(trimmed);
    return const JsonEncoder.withIndent('  ').convert(decoded);
  } catch (_) {
    return value;
  }
}

bool looksLikeHtml(String value) {
  final normalized = value.trim().toLowerCase();
  return normalized.startsWith('<!doctype html') || normalized.startsWith('<html') || normalized.contains('<body');
}
