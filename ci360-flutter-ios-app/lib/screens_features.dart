import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'sdk.dart';
import 'shell.dart';
import 'stores.dart';
import 'style.dart';

class DiagnosticsScreen extends StatefulWidget {
  const DiagnosticsScreen({super.key});
  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  Map<String, String> values = {};
  String fineLocation = 'denied';
  String coarseLocation = 'denied';
  String background = 'unavailable';

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final v = <String, String>{};
    if (CI360SDK.isInitialized) {
      v['App Version'] = await CI360SDK.value(CI360SDK.applicationVersion);
      v['Tenant ID'] = await CI360SDK.value(CI360SDK.tenantId);
      v['Tag Server'] = await CI360SDK.value(CI360SDK.tagServer);
      v['Device ID'] = await CI360SDK.value(CI360SDK.deviceId);
      v['CI 360 ID'] = await CI360SDK.value(CI360SDK.ci360Id);
      v['Session ID'] = await CI360SDK.value(CI360SDK.sessionId);
      v['Load ID'] = await CI360SDK.value(CI360SDK.loadId);
    }
    final fine = await Permission.locationWhenInUse.status;
    final background_ = await Permission.locationAlways.status;
    if (mounted) {
      setState(() {
        values = v;
        fineLocation = fine.isGranted ? 'granted' : 'denied';
        coarseLocation = fine.isGranted ? 'granted' : 'denied';
        background = background_.isGranted ? 'granted' : 'denied';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTenant = context.watch<AppState>().tenantStore.current;
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'diagnostics', title: 'Diagnostics'),
      Style.divider,
      Style.sectionLabel('SDK Values'),
      if (!CI360SDK.isInitialized)
        Style.cardGroup([Style.cardRow(title: 'Not initialized yet', subtitle: 'Tap Initialize CI 360 on Home first, then Refresh')])
      else
        Style.cardGroup(values.entries.map((e) => Style.valueRow(label: e.key, value: e.value, selectable: true)).toList()),
      Style.sectionLabel('Runtime Override'),
      Style.cardGroup([
        Style.valueRow(label: 'Gateway Host', value: activeTenant != null ? state.mobileTagServer(activeTenant.tagServer) : '-', selectable: true),
        Style.valueRow(label: 'External Tenant ID', value: activeTenant?.tenantId.isNotEmpty == true ? activeTenant!.tenantId : '-', selectable: true),
        Style.valueRow(label: 'App ID', value: activeTenant?.appId.isNotEmpty == true ? activeTenant!.appId : '-', selectable: true),
      ]),
      Style.sectionLabel('Permissions'),
      Style.cardGroup([
        Style.valueRow(label: 'Fine Location', value: fineLocation),
        Style.valueRow(label: 'Coarse Location', value: coarseLocation),
        Style.valueRow(label: 'Background', value: background),
      ]),
      Style.buttonRow([Style.primaryButton('Refresh', _refresh)]),
    ]));
  }
}

class LocationScreen extends StatelessWidget {
  const LocationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'location', title: 'Location & Geofence'),
      Style.divider,
      Style.bodyText('Start or stop CI 360 location and geofence monitoring. Runtime location permission is required.'),
      Style.buttonRow([
        Style.primaryButton('Start monitoring', () async {
          final status = await Permission.locationWhenInUse.status;
          if (!status.isGranted) {
            await Permission.locationWhenInUse.request();
            state.toast('Location permission requested');
            state.log('Location', 'Location permission requested', DebugLevel.warning);
            return;
          }
          await CI360SDK.startMonitoringLocation();
          state.toast('Requested location monitoring');
          state.log('Location', 'Requested location monitoring', DebugLevel.success);
        }),
        Style.dangerButton('Stop monitoring', () async {
          await CI360SDK.disableLocationMonitoring();
          state.toast('Stopped location monitoring');
          state.log('Location', 'Stopped location monitoring', DebugLevel.success);
        }),
      ]),
    ]));
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final tokenController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final entries = state.messageInbox.entries;
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'notifications', title: 'Notifications'),
      Style.divider,
      Style.bodyText('In-app and push message inbox. Paste a device token to register or unregister it with CI 360.'),
      Style.sectionLabel('Device Registration'),
      Style.cardGroup([Style.fieldRow(label: 'Device token', controller: tokenController)]),
      Style.buttonRow([
        Style.primaryButton('Register token', () async {
          final token = tokenController.text.trim();
          if (token.isEmpty) {
            state.toast('Device token required');
            state.log('Notifications', 'Device token required', DebugLevel.error);
            return;
          }
          await CI360SDK.registerForMobileMessages(token);
          state.toast('Token registered');
          state.log('Notifications', 'Token registered', DebugLevel.success);
        }),
      ]),
      Style.buttonRow([
        Style.primaryButton('Request notification permission', () async {
          final result = await Permission.notification.request();
          state.log('Notifications', result.isGranted ? 'Notification permission granted' : 'Notification permission denied',
              result.isGranted ? DebugLevel.success : DebugLevel.warning);
        }),
      ]),
      Style.divider,
      Style.sectionLabel('Inbox (${entries.length})'),
      Style.buttonRow([
        Style.dangerButton('Clear Inbox', () {
          state.messageInbox.clear();
          state.toast('Inbox cleared');
          state.log('Notifications', 'Inbox cleared', DebugLevel.warning);
        }),
      ]),
      if (entries.isEmpty)
        Style.cardGroup([Style.cardRow(title: 'No messages yet')])
      else
        Style.cardGroup(entries
            .map((e) => Style.valueRow(
                label: '${e.kind.name} · ${e.status.name}',
                value: e.time + (e.link != null ? ' · ${e.link}' : '')))
            .toList()),
    ]));
  }
}
