import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'sdk.dart';
import 'stores.dart';
import 'style.dart';
import 'theme.dart';
import 'screens_events.dart';
import 'screens_sdk_control.dart';
import 'screens_features.dart';
import 'screens_content_search.dart';
import 'screens_server.dart';
import 'screens_debug_log.dart';

/// Persistent blue app bar with the fixed title "CI 360 Sample Mobile App" -- matches
/// Android/iOS: the title never changes per screen, only Style.screenHeader inside the content
/// shows the current screen's own name.
PreferredSizeWidget ci360AppBar() {
  return AppBar(
    backgroundColor: Ci360Colors.primary,
    foregroundColor: Colors.white,
    centerTitle: true,
    title: const Text('CI 360 Sample Mobile App', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
  );
}

Scaffold ci360Scaffold(Widget body) {
  return Scaffold(appBar: ci360AppBar(), backgroundColor: Ci360Colors.background, body: body);
}

class RootView extends StatefulWidget {
  const RootView({super.key});
  @override
  State<RootView> createState() => _RootViewState();
}

class _RootViewState extends State<RootView> {
  final Map<String, GlobalKey<NavigatorState>> _navKeys = {
    'home': GlobalKey<NavigatorState>(),
    'info': GlobalKey<NavigatorState>(),
    'settings': GlobalKey<NavigatorState>(),
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final visibleTabs = ['home', 'info', 'settings'].where((t) => state.enabledModules.contains(t)).toList();

    if (visibleTabs.isEmpty) {
      return const Scaffold(body: _EmptyShell());
    }
    if (!visibleTabs.contains(state.selectedTab)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        state.setSelectedTab(visibleTabs.first);
      });
    }
    final currentTab = visibleTabs.contains(state.selectedTab) ? state.selectedTab : visibleTabs.first;

    Widget navigatorFor(String tab) {
      Widget root;
      switch (tab) {
        case 'home':
          root = const HomeScreen();
          break;
        case 'info':
          root = const InfoScreen();
          break;
        default:
          root = const SettingsScreen();
      }
      return Navigator(
        key: _navKeys[tab],
        onGenerateRoute: (settings) => MaterialPageRoute(builder: (_) => root),
      );
    }

    final destinations = visibleTabs.map((tab) {
      switch (tab) {
        case 'home':
          return const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home');
        case 'info':
          return const BottomNavigationBarItem(icon: Icon(Icons.info), label: 'Info');
        default:
          return const BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings');
      }
    }).toList();

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: visibleTabs.indexOf(currentTab),
            children: visibleTabs.map(navigatorFor).toList(),
          ),
          if (state.toastMessage != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 58,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.84), borderRadius: BorderRadius.circular(20)),
                  child: Text(state.toastMessage!, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: destinations.length > 1 || destinations.isNotEmpty
          ? BottomNavigationBar(
              currentIndex: visibleTabs.indexOf(currentTab),
              selectedItemColor: Ci360Colors.primary,
              unselectedItemColor: Colors.grey,
              type: BottomNavigationBarType.fixed,
              items: destinations,
              onTap: (index) => state.setSelectedTab(visibleTabs[index]),
            )
          : null,
    );
  }
}

class _EmptyShell extends StatelessWidget {
  const _EmptyShell();
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Ci360Colors.background,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('No modules enabled', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Ci360Colors.text)),
          SizedBox(height: 8),
          Text('Waiting for modules.json to enable at least one module.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Ci360Colors.muted)),
        ],
      ),
    );
  }
}

// MARK: - Home

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final enabled = state.enabledModules;

    final sdkControlRows = <Widget>[];
    if (enabled.contains('initialize')) {
      sdkControlRows.add(Style.cardRow(
        title: 'Initialize CI 360',
        subtitle: 'Initialize CI 360 mobile SDK',
        iconId: 'initialize',
        onTap: () async {
          final config = state.tenantStore.current;
          if (config == null) {
            state.toast('Save a tenant config first');
            state.log('CI 360', 'Save a tenant config first', DebugLevel.warning);
            return;
          }
          final success = await CI360SDK.initialize(
            tenantId: config.tenantId,
            appId: config.appId,
            tagServer: config.tagServer.isEmpty ? '' : state.mobileTagServer(config.tagServer),
          );
          state.toast('Initialize called');
          state.log('CI 360', 'Initialize called', success ? DebugLevel.success : DebugLevel.error);
        },
      ));
    }
    if (enabled.contains('resetDeviceId')) {
      sdkControlRows.add(Style.cardRow(
        title: 'Reset Device ID',
        subtitle: 'Reset the CI 360 device ID',
        iconId: 'resetDeviceId',
        onTap: () async {
          await CI360SDK.resetDeviceId();
          state.toast('Device ID reset');
          state.log('CI 360', 'Device ID reset', DebugLevel.success);
        },
      ));
    }
    if (enabled.contains('detachIdentity')) {
      sdkControlRows.add(Style.cardRow(
        title: 'Detach Identity',
        subtitle: 'Detach the current CI 360 identity',
        navigable: true,
        iconId: 'detachIdentity',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DetachIdentityScreen(reinitialize: false))),
      ));
    }
    if (enabled.contains('detachReinitialize')) {
      sdkControlRows.add(Style.cardRow(
        title: 'Detach & Re-Initialize',
        subtitle: 'Detach identity and initialize CI 360',
        navigable: true,
        iconId: 'detachReinitialize',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DetachIdentityScreen(reinitialize: true))),
      ));
    }
    if (enabled.contains('newSession')) {
      sdkControlRows.add(Style.cardRow(
        title: 'New Session',
        subtitle: 'Restart SDK collection without changing identity',
        iconId: 'newSession',
        onTap: () async {
          final config = state.tenantStore.current;
          await CI360SDK.newSession(
            tenantId: config?.tenantId ?? '',
            appId: config?.appId ?? '',
            tagServer: config != null ? state.mobileTagServer(config.tagServer) : '',
          );
          state.toast('New session started');
          state.log('CI 360', 'New session started', DebugLevel.success);
        },
      ));
    }
    if (enabled.contains('spotDefinitions')) {
      sdkControlRows.add(Style.cardRow(
        title: 'Spot Definitions',
        subtitle: 'Edit content and search Spot IDs',
        navigable: true,
        iconId: 'spotDefinitions',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SpotDefinitionsScreen())),
      ));
    }

    final featureRows = <Widget>[];
    void feature(String id, String title, String subtitle, String iconId, Widget Function() screen) {
      if (enabled.contains(id)) {
        featureRows.add(Style.cardRow(
          title: title,
          subtitle: subtitle,
          navigable: true,
          iconId: iconId,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen())),
        ));
      }
    }

    feature('profile', 'Profile', 'Associate a known identity with this visitor', 'profile', () => const ProfileScreen());
    feature('events', 'Events', 'Send mobile app events', 'events', () => const EventsHubScreen());
    feature('notifications', 'Notifications', 'In-app and push message inbox', 'notifications', () => const NotificationsScreen());
    feature('content', 'Content', 'Interstitial, inline, and data-only spots', 'content', () => const ContentScreen());
    feature('search', 'Search', 'JSON and HTML search spots', 'search', () => const SearchScreen());
    feature('diagnostics', 'Diagnostics', 'SDK values, runtime config, permissions', 'diagnostics', () => const DiagnosticsScreen());
    feature('location', 'Location & Geofence', 'Start or stop CI 360 location monitoring', 'location', () => const LocationScreen());
    feature('serverEvents', 'Server-Side APIs', 'Send visitor events via the server-side gateway', 'serverEvents', () => const ServerEventsScreen());
    feature('serverContent', 'Server-Side Content', 'Fetch content via the server-side gateway', 'serverContent', () => const ServerContentScreen());

    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'home', title: 'Home Screen'),
      Style.divider,
      if (sdkControlRows.isEmpty && featureRows.isEmpty) ...[
        Style.sectionLabel('SDK Control'),
        Style.cardGroup([Style.cardRow(title: 'No modules enabled', subtitle: 'Push a modules.json to enable one')]),
      ] else ...[
        if (sdkControlRows.isNotEmpty) ...[Style.sectionLabel('SDK Control'), Style.cardGroup(sdkControlRows)],
        if (featureRows.isNotEmpty) ...[Style.sectionLabel('Features'), Style.cardGroup(featureRows)],
      ],
    ]));
  }
}

// MARK: - Info

class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key});
  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  String _deviceId = 'Unavailable';
  bool _fetchingDeviceId = false;

  // Info is kept mounted the whole app lifetime (IndexedStack), so initState runs once, well
  // before the user ever taps Initialize on Home. Calling CI360SDK.deviceId() unconditionally
  // there hit SASCollector before it had a context to work with -- confirmed via logcat:
  // "Application.getPackageManager() on a null object reference" thrown from
  // MobileSdkFlutter._diagnosticString. Only fetch once actually initialized, and retry on
  // every AppState-driven rebuild (e.g. after Initialize is tapped) until it succeeds.
  //
  // Gated on CI360SDK.isEnabledNow() (the SDK's own isInitialized(), via the plugin's isEnabled
  // method) rather than the client-tracked isInitialized flag -- the flag only reflects what
  // setTenant() returned at the moment Initialize was tapped and can't be trusted for a screen
  // that's been sitting mounted since app launch.
  void _maybeFetchDeviceId() {
    if (_fetchingDeviceId || _deviceId != 'Unavailable') return;
    _fetchingDeviceId = true;
    CI360SDK.isEnabledNow().then((enabled) {
      if (!enabled) {
        _fetchingDeviceId = false;
        return;
      }
      CI360SDK.deviceId().then((value) {
        _fetchingDeviceId = false;
        if (mounted && value != null && value.trim().isNotEmpty) setState(() => _deviceId = value.trim());
      }).catchError((error) {
        _fetchingDeviceId = false;
      });
    }).catchError((error) {
      _fetchingDeviceId = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppState>().tenantStore.current;
    _maybeFetchDeviceId();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'info', title: 'Info'),
      Style.divider,
      Style.sectionLabel('Application'),
      Style.cardGroup([
        Style.valueRow(label: 'Application', value: 'CI 360 Sample Mobile App'),
        // Android's SASCollector.jar has no runtime getSDKVersion() call, so this is read from
        // the jar itself (unzip -p SASCollector.jar META-INF/MANIFEST.MF) and needs updating by
        // hand if libs/SASCollector.jar is upgraded. iOS *does* expose [SASCollector sdkVersion]
        // at runtime, but confirmed via `strings` on the bundled framework binary that the two
        // platforms are genuinely on different SDK versions here (1.90.1 vs 1.81.0) -- so this
        // still needs to stay platform-split, not a single shared constant.
        Style.valueRow(label: 'SDK Version', value: Platform.isIOS ? '1.81.0' : '1.90.1'),
        Style.valueRow(label: 'Tenant ID', value: (config?.tenantId.isNotEmpty ?? false) ? config!.tenantId : '-'),
        Style.valueRow(label: 'App ID', value: (config?.appId.isNotEmpty ?? false) ? config!.appId : '-'),
        Style.valueRow(label: 'Tag Server', value: (config?.tagServer.isNotEmpty ?? false) ? config!.tagServer : '-'),
        Style.valueRow(label: 'Device ID', value: _deviceId, selectable: true),
      ]),
    ]));
  }
}

// MARK: - Settings

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final enabled = state.enabledModules;
    final sdkControlRows = <Widget>[];
    if (enabled.contains('debugLog')) {
      sdkControlRows.add(Style.cardRow(
        title: 'Debug Log',
        subtitle: 'View recent SDK and app activity',
        navigable: true,
        iconId: 'debug',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DebugLogScreen())),
      ));
    }
    if (enabled.contains('disableSdk')) {
      sdkControlRows.add(Style.cardRow(
        title: 'Disable SDK',
        subtitle: 'Turn CI 360 collection off',
        iconId: 'disable',
        onTap: () async {
          await CI360SDK.shutdown();
          state.toast('SDK shutdown called');
          state.log('CI 360', 'SDK shutdown called', DebugLevel.success);
        },
      ));
    }

    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'settings', title: 'Settings'),
      Style.divider,
      Style.sectionLabel('Settings'),
      Style.cardGroup([
        Style.cardRow(
          title: 'App Configuration',
          subtitle: 'Tenant ID, App ID, Tag Server',
          navigable: true,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConfigScreen())),
        ),
      ]),
      if (sdkControlRows.isNotEmpty) ...[Style.sectionLabel('SDK Control'), Style.cardGroup(sdkControlRows)],
    ]));
  }
}

// MARK: - App Configuration

class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});
  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  final tenantIdController = TextEditingController();
  final appIdController = TextEditingController();
  final tagServerController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final current = context.read<AppState>().tenantStore.current;
    if (current != null) {
      tenantIdController.text = current.tenantId;
      appIdController.text = current.appId;
      tagServerController.text = current.tagServer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return ci360Scaffold(ScreenScroll(children: [
      Style.screenHeader(iconId: 'config', title: 'App Configuration'),
      Style.divider,
      Style.sectionLabel('App Configuration'),
      Style.cardGroup([
        Style.fieldRow(label: 'Tenant ID', controller: tenantIdController),
        Style.fieldRow(label: 'App ID', controller: appIdController),
        Style.fieldRow(label: 'Tag Server', controller: tagServerController),
      ]),
      Style.buttonRow([
        Style.primaryButton('Save', () async {
          final config = TenantConfig(tenantIdController.text.trim(), appIdController.text.trim(), tagServerController.text.trim());
          await state.tenantStore.save(config);
          try {
            await CI360SDK.newSession(
              tenantId: config.tenantId,
              appId: config.appId,
              tagServer: config.tagServer.isEmpty ? '' : state.mobileTagServer(config.tagServer),
            );
            state.toast('Saved and applied');
          } catch (error) {
            state.toast('Saved, but apply failed: $error');
          }
        }),
        Style.dangerButton('Clear', () async {
          await state.tenantStore.clear();
          tenantIdController.clear();
          appIdController.clear();
          tagServerController.clear();
          state.toast('Tenant cleared');
        }),
      ]),
    ]));
  }
}
