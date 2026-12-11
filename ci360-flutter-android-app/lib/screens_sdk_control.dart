import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'sdk.dart';
import 'shell.dart';
import 'stores.dart';
import 'style.dart';

class DetachIdentityScreen extends StatelessWidget {
  final bool reinitialize;
  const DetachIdentityScreen({super.key, required this.reinitialize});

  @override
  Widget build(BuildContext context) {
    final title = reinitialize ? 'Detach & Re-Initialize' : 'Detach Identity';
    final iconId = reinitialize ? 'detachReinitialize' : 'detachIdentity';
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: iconId, title: title),
      Style.divider,
      Style.bodyText('$title clears the current CI 360 identity on this device.'),
      Style.buttonRow([
        Style.primaryButton(title, () async {
          final config = state.tenantStore.current;
          final success = await CI360SDK.detachIdentity(
            reinitialize: reinitialize,
            tenantId: config?.tenantId,
            appId: config?.appId,
            tagServer: config != null ? state.mobileTagServer(config.tagServer) : null,
          );
          final message = '$title ${success ? "succeeded" : "failed"}';
          state.toast(message);
          state.log('CI 360', message, success ? DebugLevel.success : DebugLevel.error);
        }),
      ]),
    ]));
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final typeController = TextEditingController(text: 'customer_id');
  final valueController = TextEditingController();
  String _deviceId = '-';
  String _ci360Id = '-';

  @override
  void initState() {
    super.initState();
    CI360SDK.value(CI360SDK.deviceId).then((v) => mounted ? setState(() => _deviceId = v) : null);
    CI360SDK.value(CI360SDK.ci360Id).then((v) => mounted ? setState(() => _ci360Id = v) : null);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'profile', title: 'Profile'),
      Style.divider,
      Style.bodyText('Associate a known identity with the current CI 360 visitor.'),
      Style.sectionLabel('Identity'),
      Style.cardGroup([
        Style.fieldRow(label: 'Identity type', controller: typeController),
        Style.fieldRow(label: 'Identity value', controller: valueController),
      ]),
      Style.buttonRow([
        Style.primaryButton('Identify visitor', () async {
          final type = typeController.text.trim();
          final value = valueController.text.trim();
          if (type.isEmpty || value.isEmpty) {
            state.toast('Identity type and value are required');
            state.log('Profile', 'Identity type and value are required', DebugLevel.error);
            return;
          }
          final success = await CI360SDK.identify(type, value);
          final message = 'Identity ${success ? "succeeded" : "failed"}: $type';
          state.toast(message);
          state.log('Profile', message, success ? DebugLevel.success : DebugLevel.error);
        }),
      ]),
      Style.divider,
      Style.sectionLabel('Identifiers'),
      Style.cardGroup([
        Style.valueRow(label: 'Device ID', value: _deviceId, selectable: true),
        Style.valueRow(label: 'CI 360 ID', value: _ci360Id, selectable: true),
      ]),
    ]));
  }
}

class SpotDefinitionsScreen extends StatefulWidget {
  const SpotDefinitionsScreen({super.key});
  @override
  State<SpotDefinitionsScreen> createState() => _SpotDefinitionsScreenState();
}

class _SpotDefinitionsScreenState extends State<SpotDefinitionsScreen> {
  late final TextEditingController inline;
  late final TextEditingController interstitial;
  late final TextEditingController dataOnly;
  late final TextEditingController searchJson;
  late final TextEditingController searchHtml;
  late final TextEditingController serverSideContent;

  @override
  void initState() {
    super.initState();
    final current = context.read<AppState>().spotStore.current;
    inline = TextEditingController(text: current.contentInline);
    interstitial = TextEditingController(text: current.contentInterstitial);
    dataOnly = TextEditingController(text: current.contentDataOnly);
    searchJson = TextEditingController(text: current.searchJson);
    searchHtml = TextEditingController(text: current.searchHtml);
    serverSideContent = TextEditingController(text: current.serverSideContent);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'spotDefinitions', title: 'Spot Definitions'),
      Style.divider,
      Style.bodyText('Spot IDs used by Content, Search, and Server-Side Content.'),
      Style.sectionLabel('Content'),
      Style.cardGroup([
        Style.fieldRow(label: 'Inline Spot', controller: inline),
        Style.fieldRow(label: 'Interstitial Spot', controller: interstitial),
        Style.fieldRow(label: 'Data Only Spot', controller: dataOnly),
      ]),
      Style.sectionLabel('Search'),
      Style.cardGroup([
        Style.fieldRow(label: 'JSON Spot', controller: searchJson),
        Style.fieldRow(label: 'HTML Spot', controller: searchHtml),
      ]),
      Style.sectionLabel('Server-Side APIs'),
      Style.cardGroup([Style.fieldRow(label: 'Spot Content', controller: serverSideContent)]),
      Style.buttonRow([
        Style.primaryButton('Save', () async {
          final fields = [inline, interstitial, dataOnly, searchJson, searchHtml, serverSideContent];
          if (fields.any((c) => c.text.trim().isEmpty)) {
            state.toast('All spot IDs are required');
            state.log('Spot Definitions', 'All spot IDs are required', DebugLevel.error);
            return;
          }
          await state.spotStore.save(SpotSettings(
            contentInline: inline.text,
            contentInterstitial: interstitial.text,
            contentDataOnly: dataOnly.text,
            searchJson: searchJson.text,
            searchHtml: searchHtml.text,
            serverSideContent: serverSideContent.text,
          ));
          state.toast('Spot definitions saved');
          state.log('Spot Definitions', 'Spot definitions saved', DebugLevel.success);
        }),
        Style.dangerButton('Reset Defaults', () async {
          await state.spotStore.reset();
          setState(() {
            final d = state.spotStore.current;
            inline.text = d.contentInline;
            interstitial.text = d.contentInterstitial;
            dataOnly.text = d.contentDataOnly;
            searchJson.text = d.searchJson;
            searchHtml.text = d.searchHtml;
            serverSideContent.text = d.serverSideContent;
          });
          state.toast('Spot definitions reset');
          state.log('Spot Definitions', 'Spot definitions reset', DebugLevel.warning);
        }),
      ]),
    ]));
  }
}
