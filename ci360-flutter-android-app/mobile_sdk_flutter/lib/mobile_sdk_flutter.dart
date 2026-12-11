import 'mobile_sdk_flutter_platform_interface.dart';

class MobileSdkFlutter {
  Future<Map<String, dynamic>> executeOperation(
    String operation,
    Map<String, dynamic> inputs,
  ) {
    return MobileSdkFlutterPlatform.instance
        .executeOperation(operation, inputs);
  }

  void setRuntimeHostHandler(
    Future<Map<String, dynamic>> Function(
      String effect,
      Map<String, dynamic> inputs,
    ) handler,
  ) {
    MobileSdkFlutterPlatform.instance.setRuntimeHostHandler(handler);
  }

  Future<String?> getPlatformVersion() {
    return MobileSdkFlutterPlatform.instance.getPlatformVersion();
  }

  Future<void> newPage(String uri) {
    return executeOperation('sdk.page.track', {'uri': uri}).then((_) {});
  }

  Future<void> addAppEvent(String eventKey, Map<String, dynamic>? data) {
    return executeOperation('sdk.event.send', {
      'eventName': eventKey,
      'attributes': data ?? <String, dynamic>{},
    }).then((_) {});
  }

  Future<void> sendCartEvent(
    String eventKey,
    Map<String, dynamic> attributes,
    Map<String, dynamic> cartItem,
  ) {
    return executeOperation('sdk.event.cart.send', {
      'eventName': eventKey,
      'attributes': attributes,
      'cartItem': cartItem,
    }).then((_) {});
  }

  Future<bool> identity(String value, String type) {
    return executeOperation('sdk.identity.attach', {
      'identityValue': value,
      'identityType': type,
    }).then((result) => result['success'] == true);
  }

  Future<bool> detachIdentity() {
    return executeOperation('sdk.identity.detach', {})
        .then((result) => result['success'] == true);
  }

  Future<void> registerForMobileMessages(String token) {
    return executeOperation(
      'sdk.messaging.register',
      {'deviceToken': token},
    ).then((_) {});
  }

  Future<bool> handleMobileMessage(Map<String, dynamic> data) {
    // Compatibility escape hatch: consuming an incoming OS message is an
    // irreducible lifecycle hook with no canonical operation.
    return MobileSdkFlutterPlatform.instance.handleMobileMessage(data);
  }

  Future<bool> isEnabled() {
    // Compatibility-only diagnostic without a canonical output equivalent.
    return MobileSdkFlutterPlatform.instance.isEnabled();
  }

  Future<String> getSessionBindingParameter() {
    // Compatibility-only SDK-specific diagnostic.
    return MobileSdkFlutterPlatform.instance.getSessionBindingParameter();
  }

  Future<void> resetDeviceId() {
    return executeOperation('sdk.device-id.reset', {}).then((_) {});
  }

  Future<String> getDeviceId() {
    return _diagnosticString('deviceId');
  }

  Future<String> getTagServer() {
    return _diagnosticString('tagServer');
  }

  Future<String> getTenantId() {
    return _diagnosticString('tenantId');
  }

  Future<void> startMonitoringLocation() async {
    return executeOperation(
      'sdk.location.monitor',
      {'enabled': true},
    ).then((_) {});
  }

  Future<void> disableLocationMonitoring() {
    return executeOperation(
      'sdk.location.monitor',
      {'enabled': false},
    ).then((_) {});
  }

  Future<void> shutdown() {
    return executeOperation('sdk.shutdown', {}).then((_) {});
  }

  Future<String> getApplicationVersion() {
    return _diagnosticString('appVersion');
  }

  Future<void> setApplicationVersion(String appVersion) {
    // Compatibility-only staged setter. Canonical sdk.initialize reads the
    // active app configuration atomically.
    return MobileSdkFlutterPlatform.instance.setApplicationVersion(appVersion);
  }

  Future<bool> setTenant(String tenantId, String tagServer, String appId) {
    // Compatibility-only staged configuration API. Active app routes use
    // storage.tenant.manage followed by sdk.initialize.
    return MobileSdkFlutterPlatform.instance.setTenant(
      tenantId,
      tagServer,
      appId,
    );
  }

  Future<String?> getCi360Id() {
    return _diagnosticNullableString('ci360Id');
  }

  Future<void> setCi360Id(String ci360Id) {
    // Compatibility-only test hook with no canonical operation.
    return MobileSdkFlutterPlatform.instance.setCi360Id(ci360Id);
  }

  Future<String?> getSessionId() {
    return _diagnosticNullableString('sessionId');
  }

  Future<String?> getLoadId() {
    return _diagnosticNullableString('loadId');
  }

  Future<String> loadSpotData(String spotId, Map<String, dynamic>? attrs) {
    return executeOperation('sdk.content.load', {
      'spotId': spotId,
      'attributes': attrs ?? <String, dynamic>{},
    }).then((result) => result['content']?.toString() ?? '');
  }

  Future<Map<String, dynamic>> loadSpotDataWithIds(
    String spotId,
    Map<String, dynamic>? attrs,
  ) {
    return executeOperation('sdk.content.load', {
      'spotId': spotId,
      'attributes': attrs ?? <String, dynamic>{},
    });
  }

  Future<void> registerSpotViewable(String spotId) {
    return _signalSpot(spotId, 'viewable');
  }

  Future<void> registerSpotViewableWithIds({
    required String spotId,
    required String taskId,
    required String creativeId,
    String? recGroup,
  }) {
    return _signalSpot(spotId, 'viewable', taskId, creativeId, recGroup);
  }

  Future<void> registerSpotViewableWithRequestId({
    required String spotKey,
    required String taskId,
    required String creativeId,
    String? recGroup,
    required String requestId,
  }) {
    return _signalSpot(
      spotKey,
      'viewable',
      taskId,
      creativeId,
      recGroup,
      requestId,
    );
  }

  Future<void> registerSpotClicked(String spotId) {
    return _signalSpot(spotId, 'clicked');
  }

  Future<void> registerSpotClickedWithIds({
    required String spotId,
    required String taskId,
    required String creativeId,
    String? recGroup,
  }) {
    return _signalSpot(spotId, 'clicked', taskId, creativeId, recGroup);
  }

  Future<void> registerSpotClickedWithRequestId({
    required String spotKey,
    required String taskId,
    required String creativeId,
    String? recGroup,
    required String requestId,
  }) {
    return _signalSpot(
      spotKey,
      'clicked',
      taskId,
      creativeId,
      recGroup,
      requestId,
    );
  }

  Future<String> _diagnosticString(String key) => executeOperation(
        'sdk.diagnostics.read',
        const <String, dynamic>{},
      ).then((result) => result[key]?.toString() ?? '');

  Future<String?> _diagnosticNullableString(String key) => executeOperation(
        'sdk.diagnostics.read',
        const <String, dynamic>{},
      ).then((result) => result[key]?.toString());

  Future<void> _signalSpot(
    String spotId,
    String signal, [
    String? taskId,
    String? creativeId,
    String? recGroup,
    String? requestId,
  ]) {
    return executeOperation('sdk.spot.signal', {
      'spotId': spotId,
      'signal': signal,
      if (taskId != null) 'taskId': taskId,
      if (creativeId != null) 'creativeId': creativeId,
      if (recGroup != null) 'recGroup': recGroup,
      if (requestId != null) 'requestId': requestId,
    }).then((_) {});
  }
}
