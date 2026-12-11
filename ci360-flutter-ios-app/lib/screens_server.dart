import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'sdk.dart';
import 'server_side.dart';
import 'shell.dart';
import 'stores.dart';
import 'style.dart';

class ServerEventsScreen extends StatefulWidget {
  const ServerEventsScreen({super.key});
  @override
  State<ServerEventsScreen> createState() => _ServerEventsScreenState();
}

class _ServerEventsScreenState extends State<ServerEventsScreen> {
  final host = TextEditingController();
  final tenantId = TextEditingController();
  final token = TextEditingController();
  final visitorId = TextEditingController();
  final uri = TextEditingController(text: '/');
  String response = 'No response yet';

  @override
  void initState() {
    super.initState();
    final tenant = context.read<AppState>().tenantStore.current;
    if (tenant != null) {
      final full = context.read<AppState>().mobileTagServer(tenant.tagServer);
      host.text = full.endsWith('/t/mobile') ? full.substring(0, full.length - '/t/mobile'.length) : full;
      tenantId.text = tenant.tenantId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'serverEvents', title: 'Server-Side APIs'),
      Style.divider,
      Style.bodyText('Send a visitor load event through the CI 360 server-side gateway.'),
      Style.cardGroup([
        Style.fieldRow(label: 'Gateway Host', controller: host),
        Style.fieldRow(label: 'External Tenant ID', controller: tenantId),
        Style.fieldRow(label: 'Bearer Token', controller: token),
      ]),
      Style.sectionLabel('Visitor Load Event'),
      Style.cardGroup([
        Style.fieldRow(label: 'Visitor ID', controller: visitorId),
        Style.fieldRow(label: 'URI', controller: uri),
      ]),
      Style.buttonRow([
        Style.primaryButton('Send Visitor Event', () async {
          final config = ServerConfig(host.text, tenantId.text, token.text);
          final error = ServerSideContract.validate(config);
          final visitor = visitorId.text.trim();
          if (error != null) {
            state.toast(error);
            state.log('Server-Side APIs', error, DebugLevel.error);
            return;
          }
          if (visitor.isEmpty) {
            state.toast('Visitor ID is required');
            state.log('Server-Side APIs', 'Visitor ID is required', DebugLevel.error);
            return;
          }
          final appId = state.tenantStore.current?.appId ?? '';
          try {
            final result = await state.serverSideClient
                .sendVisitorEvent(config, visitor, uri.text.trim().isEmpty ? '/' : uri.text.trim(), appId);
            setState(() => response = 'HTTP ${result.status}\n${result.body}');
            state.toast('Server responded: ${result.status}');
            state.log('Server-Side APIs', 'Visitor event succeeded: HTTP ${result.status}', DebugLevel.success);
          } catch (e) {
            setState(() => response = 'Error: $e');
            state.toast('Server request failed: $e');
            state.log('Server-Side APIs', 'Visitor event failed: $e', DebugLevel.error);
          }
        }),
      ]),
      Style.sectionLabel('Response'),
      Style.cardGroup([Padding(padding: const EdgeInsets.all(12), child: SelectableText(response, style: const TextStyle(fontSize: 12)))]),
    ]));
  }
}

class ServerContentScreen extends StatefulWidget {
  const ServerContentScreen({super.key});
  @override
  State<ServerContentScreen> createState() => _ServerContentScreenState();
}

class _ServerContentScreenState extends State<ServerContentScreen> {
  final host = TextEditingController();
  final tenantId = TextEditingController();
  final token = TextEditingController();
  final identityType = TextEditingController(text: '_ci360_id');
  final identityValue = TextEditingController();
  String response = 'No response yet';

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final tenant = state.tenantStore.current;
    if (tenant != null) {
      final full = state.mobileTagServer(tenant.tagServer);
      host.text = full.endsWith('/t/mobile') ? full.substring(0, full.length - '/t/mobile'.length) : full;
      tenantId.text = tenant.tenantId;
    }
    CI360SDK.value(CI360SDK.ci360Id).then((v) => mounted ? setState(() => identityValue.text = v) : null);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final spots = state.spotStore.current;
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'serverContent', title: 'Server-Side Content'),
      Style.divider,
      Style.bodyText('Fetch personalized content through the CI 360 server-side gateway.'),
      Style.cardGroup([
        Style.fieldRow(label: 'Gateway Host', controller: host),
        Style.fieldRow(label: 'External Tenant ID', controller: tenantId),
        Style.fieldRow(label: 'Bearer Token', controller: token),
      ]),
      Style.sectionLabel('Spot Content: ${spots.serverSideContent}'),
      Style.cardGroup([
        Style.fieldRow(label: 'Identity Type', controller: identityType),
        Style.fieldRow(label: 'Identity Value', controller: identityValue),
      ]),
      Style.buttonRow([
        Style.primaryButton('Fetch Content', () async {
          final config = ServerConfig(host.text, tenantId.text, token.text);
          final error = ServerSideContract.validate(config);
          final idValue = identityValue.text.trim();
          if (error != null) {
            state.toast(error);
            state.log('Server-Side Content', error, DebugLevel.error);
            return;
          }
          if (idValue.isEmpty) {
            state.toast('Identity Value is required');
            state.log('Server-Side Content', 'Identity Value is required', DebugLevel.error);
            return;
          }
          try {
            final result = await state.serverSideClient.fetchContent(config, identityType.text, idValue, spots.serverSideContent);
            setState(() => response = 'HTTP ${result.status}\n${result.body}');
            state.toast('Server responded: ${result.status}');
            state.log('Server-Side Content', 'Fetch succeeded: HTTP ${result.status}', DebugLevel.success);
          } catch (e) {
            setState(() => response = 'Error: $e');
            state.toast('Fetch failed: $e');
            state.log('Server-Side Content', 'Fetch failed: $e', DebugLevel.error);
          }
        }),
        Style.dangerButton('Register Click', () async {
          await CI360SDK.registerSpotClicked(spots.serverSideContent);
          state.toast('Click registered');
          state.log('Server-Side Content', 'registerSpotClicked() called', DebugLevel.success);
        }),
      ]),
      Style.sectionLabel('Response'),
      Style.cardGroup([Padding(padding: const EdgeInsets.all(12), child: SelectableText(response, style: const TextStyle(fontSize: 12)))]),
    ]));
  }
}
