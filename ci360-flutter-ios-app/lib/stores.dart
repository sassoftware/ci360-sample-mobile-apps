import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// MARK: Debug Log

enum DebugLevel { info, debug, success, warning, error }

class DebugEntry {
  final int id;
  final String time;
  final String source;
  final DebugLevel level;
  final String message;
  DebugEntry(this.id, this.time, this.source, this.level, this.message);
}

String _now() {
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
}

/// In-memory ring buffer of recent SDK/app actions -- mirrors the Android/iOS DebugLogStore
/// (capacity 200, newest first).
class DebugLogStore extends ChangeNotifier {
  final List<DebugEntry> entries = [];
  int _nextId = 1;
  static const capacity = 200;

  void add(String source, String message, [DebugLevel level = DebugLevel.info]) {
    entries.insert(0, DebugEntry(_nextId++, _now(), source, level, message));
    if (entries.length > capacity) entries.removeRange(capacity, entries.length);
    notifyListeners();
  }

  List<DebugEntry> snapshot([Set<DebugLevel>? levels]) {
    if (levels == null) return entries;
    return entries.where((e) => levels.contains(e.level)).toList();
  }

  void clear() {
    entries.clear();
    notifyListeners();
  }
}

// MARK: Tenant config

class TenantConfig {
  final String tenantId;
  final String appId;
  final String tagServer;
  TenantConfig(this.tenantId, this.appId, this.tagServer);
}

/// One record only -- deliberately no preset list. Mirrors the Android/iOS TenantConfigStore.
class TenantConfigStore extends ChangeNotifier {
  TenantConfig? current;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final tenantId = prefs.getString('ci360_tenant_id') ?? '';
    final appId = prefs.getString('ci360_app_id') ?? '';
    final tagServer = prefs.getString('ci360_tag_server') ?? '';
    current = (tenantId.isEmpty && appId.isEmpty && tagServer.isEmpty) ? null : TenantConfig(tenantId, appId, tagServer);
    notifyListeners();
  }

  Future<void> save(TenantConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ci360_tenant_id', config.tenantId);
    await prefs.setString('ci360_app_id', config.appId);
    await prefs.setString('ci360_tag_server', config.tagServer);
    await load();
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('ci360_tenant_id');
    await prefs.remove('ci360_app_id');
    await prefs.remove('ci360_tag_server');
    await load();
  }
}

// MARK: Spot settings

class SpotSettings {
  final String contentInline;
  final String contentInterstitial;
  final String contentDataOnly;
  final String searchJson;
  final String searchHtml;
  final String serverSideContent;
  const SpotSettings({
    this.contentInline = 'InlineSpot',
    this.contentInterstitial = 'InterstitialSpot',
    this.contentDataOnly = 'DataOnlySpot',
    this.searchJson = 'JsonSpot',
    this.searchHtml = 'HtmlSpot',
    this.serverSideContent = 'ServerSideSpot',
  });
}

/// Spot IDs the Content, Search, and Server-Side Content screens read from. Mirrors the
/// Android/iOS SpotSettingsStore.
class SpotSettingsStore extends ChangeNotifier {
  SpotSettings current = const SpotSettings();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    const d = SpotSettings();
    String v(String key, String fallback) {
      final value = prefs.getString('ci360_spot_$key')?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    current = SpotSettings(
      contentInline: v('contentInline', d.contentInline),
      contentInterstitial: v('contentInterstitial', d.contentInterstitial),
      contentDataOnly: v('contentDataOnly', d.contentDataOnly),
      searchJson: v('searchJson', d.searchJson),
      searchHtml: v('searchHtml', d.searchHtml),
      serverSideContent: v('serverSideContent', d.serverSideContent),
    );
    notifyListeners();
  }

  Future<void> save(SpotSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ci360_spot_contentInline', settings.contentInline.trim());
    await prefs.setString('ci360_spot_contentInterstitial', settings.contentInterstitial.trim());
    await prefs.setString('ci360_spot_contentDataOnly', settings.contentDataOnly.trim());
    await prefs.setString('ci360_spot_searchJson', settings.searchJson.trim());
    await prefs.setString('ci360_spot_searchHtml', settings.searchHtml.trim());
    await prefs.setString('ci360_spot_serverSideContent', settings.serverSideContent.trim());
    await load();
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in ['contentInline', 'contentInterstitial', 'contentDataOnly', 'searchJson', 'searchHtml', 'serverSideContent']) {
      await prefs.remove('ci360_spot_$key');
    }
    await load();
  }
}

// MARK: Message inbox

enum MessageKind { push, inApp }
enum MessageStatus { action, dismissed }

class MessageEntry {
  final MessageKind kind;
  final MessageStatus status;
  final String time;
  final String? link;
  MessageEntry(this.kind, this.status, this.time, this.link);
}

/// In-memory inbox of CI 360 mobile-messaging callbacks. Mirrors the Android/iOS
/// MessageInboxStore (capacity 100).
class MessageInboxStore extends ChangeNotifier {
  final List<MessageEntry> entries = [];
  static const capacity = 100;

  void add(MessageKind kind, MessageStatus status, [String? link]) {
    entries.insert(0, MessageEntry(kind, status, _now(), link));
    if (entries.length > capacity) entries.removeRange(capacity, entries.length);
    notifyListeners();
  }

  void clear() {
    entries.clear();
    notifyListeners();
  }
}
