import 'package:mobile_sdk_flutter/mobile_sdk_flutter.dart';

const _appVersion = '1.0.0';

/// Thin wrapper over the real SASCollector Flutter plugin, mirroring the exact call sites the
/// Android/iOS apps make -- same actions, same evidence trail.
class CI360SDK {
  CI360SDK._();

  static final MobileSdkFlutter _sdk = MobileSdkFlutter();

  /// Tracked client-side, same as the native apps -- several SDK getters are unsafe before
  /// initialize.
  static bool isInitialized = false;

  /// Authoritative check against the native SDK's own isInitialized() (exposed by the plugin as
  /// isEnabled) -- unlike the client-side flag above, this can't drift from the SDK's real state.
  static Future<bool> isEnabledNow() => _sdk.isEnabled();

  static bool _runtimeHostRegistered = false;
  static Map<String, String> _activeTenant = const {};
  static bool _disabled = false;

  // The plugin's setTenant()/isEnabled() etc. are explicitly documented as "compatibility-only" --
  // every real operation (executeOperation, used by init/identity/events/diagnostics/...) requires
  // a RuntimeHost registered first, or the native side blocks for 30s waiting on a reverse channel
  // request nobody answers, then fails with a generic operation_timeout (confirmed via logcat: this
  // is exactly what silently broke Device ID -- isEnabledNow() was true, but getDeviceId() (routed
  // through sdk.diagnostics.read -> executeOperation) hung the full 30s because nothing had ever
  // registered a handler for CI360RuntimeHostRequest). Effect contract ported from this SDK's
  // reference Flutter integration module, trimmed to this app's single-tenant model.
  static void _ensureRuntimeHostRegistered() {
    if (_runtimeHostRegistered) return;
    _runtimeHostRegistered = true;
    _sdk.setRuntimeHostHandler((effect, inputs) async {
      switch (effect) {
        case 'ACTIVE_CONFIGURATION_READ':
          return {
            'appVersion': _appVersion,
            'tenantId': _activeTenant['tenantId'] ?? '',
            'appId': _activeTenant['appId'] ?? '',
            'tagServer': _activeTenant['tagServer'] ?? '',
            'disabled': _disabled,
          };
        case 'SDK_DISABLED_STATE_WRITE':
          _disabled = inputs['disabled'] == true;
          return {'disabled': _disabled};
        case 'STORAGE_TENANT_MANAGE':
          final command = inputs['command'] as String? ?? '';
          if (command == 'save') {
            final tenant = Map<String, dynamic>.from(inputs['tenant'] as Map? ?? const {});
            _activeTenant = {
              'tenantId': (tenant['tenantId'] ?? '').toString(),
              'appId': (tenant['appId'] ?? '').toString(),
              'tagServer': (tenant['tagServer'] ?? '').toString(),
            };
          }
          return {'tenant': _activeTenant};
        case 'STORAGE_DEBUG_LOG_MANAGE':
          return {'entries': const []};
        case 'STORAGE_NOTIFICATIONS_MANAGE':
          return {'messages': const []};
        case 'PRESENT_CONTENT':
          return {'loaded': false, 'presentationRequested': true};
        default:
          throw UnsupportedError('Unknown CI360 runtime-host effect: $effect');
      }
    });
  }

  static Future<bool> initialize({required String tenantId, required String appId, required String tagServer}) async {
    _ensureRuntimeHostRegistered();
    final result = await _sdk.executeOperation('sdk.initialize', {
      'tenant': {'tenantId': tenantId, 'appId': appId, 'tagServer': tagServer},
    });
    final success = result['success'] == true;
    isInitialized = success;
    return success;
  }

  static Future<void> resetDeviceId() => _sdk.resetDeviceId();

  static Future<void> shutdown() async {
    await _sdk.shutdown();
    isInitialized = false;
  }

  static Future<bool> newSession({required String tenantId, required String appId, required String tagServer}) async {
    await _sdk.shutdown();
    return initialize(tenantId: tenantId, appId: appId, tagServer: tagServer);
  }

  static Future<bool> detachIdentity({bool reinitialize = false, String? tenantId, String? appId, String? tagServer}) async {
    final success = await _sdk.detachIdentity();
    if (reinitialize && success) {
      await initialize(tenantId: tenantId ?? '', appId: appId ?? '', tagServer: tagServer ?? '');
    }
    return success;
  }

  static Future<bool> identify(String type, String value) => _sdk.identity(value, type);

  static Future<void> newPage(String uri) => _sdk.newPage(uri);

  static Future<void> addAppEvent(String name, Map<String, dynamic> attributes) => _sdk.addAppEvent(name, attributes);

  static Future<void> addCartEvent(String name, Map<String, dynamic> attributes, Map<String, dynamic> cartItem) =>
      _sdk.sendCartEvent(name, attributes, cartItem);

  static Future<void> registerForMobileMessages(String token) => _sdk.registerForMobileMessages(token);

  static Future<String> loadSpotData(String spotId) => _sdk.loadSpotData(spotId, const {});

  static Future<void> registerSpotViewable(String spotId) => _sdk.registerSpotViewable(spotId);

  static Future<void> registerSpotClicked(String spotId) => _sdk.registerSpotClicked(spotId);

  static Future<void> startMonitoringLocation() => _sdk.startMonitoringLocation();

  static Future<void> disableLocationMonitoring() => _sdk.disableLocationMonitoring();

  static Future<String> value(Future<String?> Function() fetch, {String fallback = '-'}) async {
    if (!isInitialized) return fallback;
    try {
      return (await fetch()) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static Future<String?> deviceId() => _sdk.getDeviceId();
  static Future<String?> tenantId() => _sdk.getTenantId();
  static Future<String?> tagServer() => _sdk.getTagServer();
  static Future<String?> applicationVersion() => _sdk.getApplicationVersion();
  static Future<String?> ci360Id() => _sdk.getCi360Id();
  static Future<String?> sessionId() => _sdk.getSessionId();
  static Future<String?> loadId() => _sdk.getLoadId();
}
