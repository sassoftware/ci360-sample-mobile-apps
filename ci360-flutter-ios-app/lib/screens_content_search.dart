import 'package:flutter/material.dart';
import 'package:mobile_sdk_flutter/sas_collector_sdk.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'app_state.dart';
import 'sdk.dart';
import 'shell.dart';
import 'stores.dart';
import 'style.dart';

class ContentScreen extends StatefulWidget {
  const ContentScreen({super.key});
  @override
  State<ContentScreen> createState() => _ContentScreenState();
}

class _ContentScreenState extends State<ContentScreen> {
  SASCollectorInterstitialAdViewController? _interstitialController;
  String _dataOnlyResponse = 'No data loaded yet';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final spots = state.spotStore.current;
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'content', title: 'Content'),
      Style.divider,
      Style.sectionLabel('Interstitial Spot: ${spots.contentInterstitial}'),
      SizedBox(
        width: 0,
        height: 0,
        child: SASCollectorInterstitialAdView(
          spotID: spots.contentInterstitial,
          onCreated: (controller) => _interstitialController = controller,
        ),
      ),
      Style.buttonRow([
        Style.primaryButton('Show Interstitial Content', () async {
          try {
            await _interstitialController?.showAd();
            state.log('Content', 'Interstitial load requested', DebugLevel.debug);
          } catch (error) {
            state.log('Content', 'Interstitial failed: $error', DebugLevel.error);
          }
        }),
      ]),
      Style.divider,
      Style.sectionLabel('Inline Spot: ${spots.contentInline}'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: SizedBox(
          height: 220,
          child: SASCollectorInlineAdView(
            spotID: spots.contentInline,
            onCreated: (_) => state.log('Content', 'Inline spot loaded', DebugLevel.success),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Style.divider,
      Style.sectionLabel('Data Only Spot: ${spots.contentDataOnly}'),
      Style.cardGroup([
        Padding(
          padding: const EdgeInsets.all(12),
          child: SelectableText(_dataOnlyResponse, style: const TextStyle(fontSize: 12)),
        ),
      ]),
      Style.buttonRow([
        Style.primaryButton('Load Data', () async {
          try {
            final data = await CI360SDK.loadSpotData(spots.contentDataOnly);
            setState(() => _dataOnlyResponse = data.isEmpty ? 'No content for spot' : data);
            await CI360SDK.registerSpotViewable(spots.contentDataOnly);
            state.log('Content', 'registerSpotViewable() called', DebugLevel.success);
          } catch (error) {
            state.log('Content', 'Spot load failed: $error', DebugLevel.error);
          }
        }),
        Style.dangerButton('Register Click', () async {
          await CI360SDK.registerSpotClicked(spots.contentDataOnly);
          state.toast('Click registered');
          state.log('Content', 'registerSpotClicked() called', DebugLevel.success);
        }),
      ]),
    ]));
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _jsonResponse = 'No JSON loaded yet';
  late final WebViewController _webController;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final spots = state.spotStore.current;
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'search', title: 'Search'),
      Style.divider,
      Style.sectionLabel('JSON Spot: ${spots.searchJson}'),
      Style.cardGroup([
        Padding(padding: const EdgeInsets.all(12), child: SelectableText(_jsonResponse, style: const TextStyle(fontSize: 12))),
      ]),
      Style.buttonRow([
        Style.primaryButton('Load JSON Content', () async {
          try {
            final data = await CI360SDK.loadSpotData(spots.searchJson);
            setState(() => _jsonResponse = prettyJson(data));
            await CI360SDK.registerSpotViewable(spots.searchJson);
            state.log('Search', 'JSON spot rendered and viewable registered', DebugLevel.success);
          } catch (error) {
            state.log('Search', 'JSON spot load failed: $error', DebugLevel.error);
          }
        }),
        Style.dangerButton('Register JSON Click', () async {
          await CI360SDK.registerSpotClicked(spots.searchJson);
          state.toast('Click registered');
          state.log('Search', 'JSON click registered', DebugLevel.success);
        }),
      ]),
      Style.divider,
      Style.sectionLabel('HTML Spot: ${spots.searchHtml}'),
      Style.buttonRow([
        Style.primaryButton('Load HTML Content', () async {
          try {
            final data = await CI360SDK.loadSpotData(spots.searchHtml);
            final html = looksLikeHtml(data) ? data : '<pre>${data.replaceAll('&', '&amp;').replaceAll('<', '&lt;')}</pre>';
            await _webController.loadHtmlString(html);
            await CI360SDK.registerSpotViewable(spots.searchHtml);
            state.log('Search', 'HTML spot rendered and viewable registered', DebugLevel.success);
          } catch (error) {
            state.log('Search', 'HTML spot load failed: $error', DebugLevel.error);
          }
        }),
        Style.dangerButton('Register HTML Click', () async {
          await CI360SDK.registerSpotClicked(spots.searchHtml);
          state.toast('Click registered');
          state.log('Search', 'HTML click registered', DebugLevel.success);
        }),
      ]),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: SizedBox(height: 300, child: WebViewWidget(controller: _webController)),
      ),
      const SizedBox(height: 20),
    ]));
  }
}
