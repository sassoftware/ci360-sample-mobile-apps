import 'dart:convert';
import 'package:http/http.dart' as http;

class ServerConfig {
  final String gatewayHost;
  final String externalTenantId;
  final String bearerToken;
  ServerConfig(this.gatewayHost, this.externalTenantId, this.bearerToken);
}

class ServerResponse {
  final int status;
  final String body;
  ServerResponse(this.status, this.body);
}

/// URL building and request-body shaping for CI 360's server-side REST gateway. Mirrors the
/// Android/iOS ServerSide (visitor events + content endpoints only).
class ServerSideContract {
  ServerSideContract._();

  static String? validate(ServerConfig config) {
    if (config.gatewayHost.isEmpty) return 'Gateway Host is required.';
    if (config.externalTenantId.isEmpty) return 'External Tenant ID is required.';
    if (config.bearerToken.isEmpty) return 'Bearer Token is required.';
    return null;
  }

  static String _gateway(String host) {
    var trimmed = host.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static String visitorEventsUrl(ServerConfig config, String visitorId) =>
      '${_gateway(config.gatewayHost)}/t/events/e/${Uri.encodeComponent(config.externalTenantId.trim())}/${Uri.encodeComponent(visitorId.trim())}';

  static String contentUrl(ServerConfig config, String idType, String idValue, String spotKey) =>
      '${_gateway(config.gatewayHost)}/t/content/${Uri.encodeComponent(config.externalTenantId.trim())}/id_type=${Uri.encodeComponent(idType)}/id_value=${Uri.encodeComponent(idValue)}/spotkey=${Uri.encodeComponent(spotKey)}';

  static String loadEvent(String uri, String appId) {
    return jsonEncode({
      'eventName': 'load',
      'channel': 'mobile',
      'uri': uri.trim(),
      'clientTime': DateTime.now().toUtc().toIso8601String(),
      'mobile': {'appId': appId.trim()},
    });
  }
}

/// Plain http client -- mirrors the Android/iOS apps' bare HTTP client, always call from an
/// async context (Dart's http calls don't block the UI isolate by default).
class ServerSideClient {
  Future<ServerResponse> sendVisitorEvent(ServerConfig config, String visitorId, String uri, String appId) async {
    final response = await http.post(
      Uri.parse(ServerSideContract.visitorEventsUrl(config, visitorId)),
      headers: {
        'Accept': 'application/json, text/html, */*',
        'Authorization': 'Bearer ${config.bearerToken.trim()}',
        'Content-Type': 'application/x-ndjson',
      },
      body: ServerSideContract.loadEvent(uri, appId),
    );
    return ServerResponse(response.statusCode, response.body);
  }

  Future<ServerResponse> fetchContent(ServerConfig config, String idType, String idValue, String spotKey) async {
    final response = await http.get(
      Uri.parse(ServerSideContract.contentUrl(config, idType, idValue, spotKey)),
      headers: {
        'Accept': 'application/json, text/html, */*',
        'Authorization': 'Bearer ${config.bearerToken.trim()}',
      },
    );
    return ServerResponse(response.statusCode, response.body);
  }
}
