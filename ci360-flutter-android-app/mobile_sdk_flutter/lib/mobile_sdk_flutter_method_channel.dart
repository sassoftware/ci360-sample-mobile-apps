import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'mobile_sdk_flutter_platform_interface.dart';

/// An implementation of [MobileSdkFlutterPlatform] that uses method channels.
class MethodChannelMobileSdkFlutter extends MobileSdkFlutterPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('mobile_sdk_flutter');

  Future<Map<String, dynamic>> Function(
    String effect,
    Map<String, dynamic> inputs,
  )? _runtimeHostHandler;

  @override
  Future<Map<String, dynamic>> executeOperation(
    String operation,
    Map<String, dynamic> inputs,
  ) async {
    final result = await methodChannel.invokeMapMethod<String, dynamic>(
      'executeOperation',
      {'operation': operation, 'inputs': inputs},
    );
    return result ?? <String, dynamic>{};
  }

  @override
  void setRuntimeHostHandler(
    Future<Map<String, dynamic>> Function(
      String effect,
      Map<String, dynamic> inputs,
    ) handler,
  ) {
    _runtimeHostHandler = handler;
    methodChannel.setMethodCallHandler((call) async {
      if (call.method != 'CI360RuntimeHostRequest') {
        throw MissingPluginException('Unknown native callback ${call.method}');
      }
      final arguments = Map<String, dynamic>.from(call.arguments as Map);
      final inputs = Map<String, dynamic>.from(
        arguments['inputs'] as Map? ?? const <String, dynamic>{},
      );
      return _runtimeHostHandler!(
        arguments['effect'] as String? ?? '',
        inputs,
      );
    });
  }

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }

  @override
  Future<void> newPage(String uri) async {
    return await methodChannel.invokeMethod('newPage', {'uri': uri});
  }

  @override
  Future<void> addAppEvent(String eventKey, Map<String, dynamic>? data) async {
    return await methodChannel.invokeMethod('addAppEvent', <String, dynamic>{
      'eventKey': eventKey,
      'data': data,
    });
  }

  @override
  Future<void> sendCartEvent(
    String eventKey,
    Map<String, dynamic> attributes,
    Map<String, dynamic> cartItem,
  ) async {
    return methodChannel.invokeMethod('sendCartEvent', <String, dynamic>{
      'eventKey': eventKey,
      'attributes': attributes,
      'cartItem': cartItem,
    });
  }

  @override
  Future<bool> identity(String value, String type) async {
    return await methodChannel.invokeMethod('identity', {
      'value': value,
      'type': type,
    });
  }

  @override
  Future<bool> detachIdentity() async {
    return await methodChannel.invokeMethod('detachIdentity');
  }

  @override
  Future<void> registerForMobileMessages(String token) async {
    return await methodChannel.invokeMethod('registerForMobileMessages', {
      'token': token,
    });
  }

  @override
  Future<bool> handleMobileMessage(Map<String, dynamic> data) async {
    return await methodChannel.invokeMethod('handleMobileMessage', {
      'data': data,
    });
  }

  @override
  Future<bool> isEnabled() async {
    return await methodChannel.invokeMethod('isEnabled');
  }

  @override
  Future<String> getSessionBindingParameter() async {
    return await methodChannel.invokeMethod('getSessionBindingParameter');
  }

  @override
  Future<void> resetDeviceId() async {
    return await methodChannel.invokeMethod('resetDeviceId');
  }

  @override
  Future<String> getDeviceId() async {
    return await methodChannel.invokeMethod('getDeviceId');
  }

  @override
  Future<String> getTenantId() async {
    return await methodChannel.invokeMethod('getTenantId');
  }

  @override
  Future<void> setTenantId(String tenantId) async {
    return await methodChannel.invokeMethod('setTenantId', {
      'tenantId': tenantId,
    });
  }

  @override
  Future<String> getTagServer() async {
    return await methodChannel.invokeMethod('getTagServer');
  }

  @override
  Future<void> setTagServer(String tagServer) async {
    return methodChannel.invokeMethod('setTagServer', {'tagServer': tagServer});
  }

  @override
  Future<void> startMonitoringLocation() async {
    return methodChannel.invokeMethod('startMonitoringLocation');
  }

  @override
  Future<void> disableLocationMonitoring() async {
    return methodChannel.invokeMethod('disableLocationMonitoring');
  }

  @override
  Future<void> shutdown() async {
    return methodChannel.invokeMethod('shutdown');
  }

  @override
  Future<String> getApplicationVersion() async {
    return await methodChannel.invokeMethod('getApplicationVersion');
  }

  @override
  Future<void> setApplicationVersion(String appVersion) async {
    return methodChannel.invokeMethod('setApplicationVersion', {
      'appVersion': appVersion,
    });
  }

  @override
  Future<String> getSDKVersion() async {
    return await methodChannel.invokeMethod('getSDKVersion');
  }

  @override
  Future<bool> setTenant(
    String tenantId,
    String tagServer,
    String appId,
  ) async {
    return await methodChannel.invokeMethod('setTenant', {
      'tenantId': tenantId,
      'tagServer': tagServer,
      'appId': appId,
    });
  }

  @override
  Future<void> setMobileMessagingDelegate2() async {
    return await methodChannel.invokeMethod('setMobileMessagingDelegate2');
  }

  @override
  Future<String?> getCi360Id() async {
    return await methodChannel.invokeMethod<String>('getCi360Id');
  }

  @override
  Future<void> setCi360Id(String ci360Id) async {
    return await methodChannel.invokeMethod('setCi360Id', {
      'ci360Id': ci360Id,
    });
  }

  @override
  Future<String?> getSessionId() async {
    return await methodChannel.invokeMethod<String>('getSessionId');
  }

  @override
  Future<String?> getLoadId() async {
    return await methodChannel.invokeMethod<String>('getLoadId');
  }

  @override
  Future<String> loadSpotData(
    String spotId,
    Map<String, dynamic>? attrs,
  ) async {
    return await methodChannel.invokeMethod('loadSpotData', {
          'spotId': spotId,
          'attrs': attrs,
        }) ??
        '';
  }

  @override
  Future<Map<String, dynamic>> loadSpotDataWithIds(
    String spotId,
    Map<String, dynamic>? attrs,
  ) async {
    final result = await methodChannel.invokeMapMethod<String, dynamic>(
      'loadSpotDataWithIds',
      {'spotId': spotId, 'attrs': attrs},
    );
    return result ?? {};
  }

  @override
  Future<void> registerSpotViewable(String spotId) async {
    return await methodChannel.invokeMethod('registerSpotViewable', {
      'spotId': spotId,
    });
  }

  @override
  Future<void> registerSpotViewableWithIds({
    required String spotId,
    required String taskId,
    required String creativeId,
    String? recGroup,
  }) async {
    return await methodChannel.invokeMethod('registerSpotViewableWithIds', {
      'spotId': spotId,
      'taskId': taskId,
      'creativeId': creativeId,
      'recGroup': recGroup,
    });
  }

  @override
  Future<void> registerSpotViewableWithRequestId({
    required String spotKey,
    required String taskId,
    required String creativeId,
    String? recGroup,
    required String requestId,
  }) async {
    return await methodChannel
        .invokeMethod('registerSpotViewableWithRequestId', {
      'spotKey': spotKey,
      'taskId': taskId,
      'creativeId': creativeId,
      'recGroup': recGroup,
      'requestId': requestId,
    });
  }

  @override
  Future<void> registerSpotClicked(String spotId) async {
    return await methodChannel.invokeMethod('registerSpotClicked', {
      'spotId': spotId,
    });
  }

  @override
  Future<void> registerSpotClickedWithIds({
    required String spotId,
    required String taskId,
    required String creativeId,
    String? recGroup,
  }) async {
    return await methodChannel.invokeMethod('registerSpotClickedWithIds', {
      'spotId': spotId,
      'taskId': taskId,
      'creativeId': creativeId,
      'recGroup': recGroup,
    });
  }

  @override
  Future<void> registerSpotClickedWithRequestId({
    required String spotKey,
    required String taskId,
    required String creativeId,
    String? recGroup,
    required String requestId,
  }) async {
    return await methodChannel
        .invokeMethod('registerSpotClickedWithRequestId', {
      'spotKey': spotKey,
      'taskId': taskId,
      'creativeId': creativeId,
      'recGroup': recGroup,
      'requestId': requestId,
    });
  }
}
