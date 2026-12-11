import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Which Home/Info/Settings modules are enabled -- read from a JSON file an external tool
/// pushes into this app's own documents dir (mirrors the Android/iOS apps' ModuleConfig).
/// Missing or unreadable file means "everything enabled".
class ModuleConfig {
  ModuleConfig._();

  static const List<String> all = [
    'home', 'info', 'settings',
    'initialize', 'resetDeviceId', 'disableSdk', 'events', 'debugLog',
    'profile', 'notifications', 'content', 'search', 'diagnostics', 'location',
    'detachIdentity', 'detachReinitialize', 'newSession', 'spotDefinitions',
    'serverEvents', 'serverContent',
  ];

  static Future<File> modulesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/modules.json');
  }

  static Future<Set<String>> enabled() async {
    try {
      final file = await modulesFile();
      if (!await file.exists()) return all.toSet();
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final list = (json['enabled'] as List?)?.cast<String>();
      if (list == null) return all.toSet();
      return list.toSet();
    } catch (_) {
      return all.toSet();
    }
  }
}
