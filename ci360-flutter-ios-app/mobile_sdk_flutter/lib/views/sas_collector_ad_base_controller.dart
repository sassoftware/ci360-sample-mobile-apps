import 'package:flutter/services.dart';

typedef AdLoadFailedHandler = void Function(String error, String url);
typedef AdWillBeginActionHandler = void Function(bool willBeginAction);
typedef AdWillExpandHandler = void Function(String url, bool willExpand);
typedef AdWillCloseHandler = void Function(bool willClose);

class SASCollectorAdBaseController {
  SASCollectorAdBaseController(String channelId)
      : channel = MethodChannel(channelId) {
    channel.setMethodCallHandler(_handleMethodCall);
  }

  final MethodChannel channel;

  void Function() onDefaultLoadedHandler = _noOp;
  void Function() onLoadedHandler = _noOp;
  AdLoadFailedHandler onLoadFailedHandler = _noOpLoadFailed;
  AdWillBeginActionHandler onWillBeginActionHandler = _noOpBool;
  void Function() onActionFinishedHandler = _noOp;
  AdWillExpandHandler onWillExpandHandler = _noOpWillExpand;
  void Function() onExpandFinishedHandler = _noOp;
  AdWillCloseHandler onWillCloseHandler = _noOpBool;
  void Function() onClosedHandler = _noOp;
  void Function(bool) onWillResizeHandler = _noOpBool;
  void Function() onResizeFinishedHandler = _noOp;

  Future<void> _handleMethodCall(MethodCall call) async {
    final arguments = call.arguments is Map
        ? Map<String, Object?>.from(call.arguments as Map)
        : const <String, Object?>{};
    switch (call.method) {
      case 'adLoaded':
        onLoadedHandler();
      case 'adDefaultLoaded':
        onDefaultLoadedHandler();
      case 'adLoadFailed':
        onLoadFailedHandler(
          arguments['error']?.toString() ?? '',
          arguments['url']?.toString() ?? '',
        );
      case 'adWillClose':
        onWillCloseHandler(arguments['willClose'] as bool);
      case 'adClosed':
        onClosedHandler();
      case 'adWillBeginAction':
        onWillBeginActionHandler(arguments['willBeginAction'] as bool);
      case 'adActionFinished':
        onActionFinishedHandler();
      case 'adWillResize':
        onWillResizeHandler(arguments['willResize'] as bool);
      case 'adResizeFinished':
        onResizeFinishedHandler();
      case 'adWillExpand':
        onWillExpandHandler(
          arguments['url'] as String,
          arguments['willExpand'] as bool,
        );
      case 'adExpandFinished':
        onExpandFinishedHandler();
    }
  }

  static void _noOp() {}
  static void _noOpBool(bool _) {}
  static void _noOpLoadFailed(String _, String __) {}
  static void _noOpWillExpand(String _, bool __) {}
}
