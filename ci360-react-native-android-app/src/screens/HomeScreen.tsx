import React from 'react';
import {ScrollView} from 'react-native';
import {useNavigation} from '@react-navigation/native';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, CardRow} from '../style';
import {CI360SDK} from '../sdk';
import {loadTenantConfig} from '../stores';
import {showToast} from '../toast';

type ActionRow = {id: string; title: string; subtitle: string; navigable?: boolean; onPress: () => void};

export default function HomeScreen({enabled}: {enabled: Set<string>}) {
  const navigation = useNavigation<any>();

  const withSavedConfig = async (run: (tenantId: string, appId: string, tagServer: string) => Promise<void>) => {
    const config = await loadTenantConfig();
    if (!config.tenantId) {
      showToast('Save a tenant config first');
      return;
    }
    await run(config.tenantId, config.appId, config.tagServer);
  };

  const sdkControlAll: ActionRow[] = [
    {
      id: 'initialize',
      title: 'Initialize CI 360',
      subtitle: 'Initialize CI 360 mobile SDK',
      onPress: () =>
        withSavedConfig(async (tenantId, appId, tagServer) => {
          await CI360SDK.initialize(tenantId, appId, tagServer);
          showToast('Initialize called');
        }),
    },
    {
      id: 'resetDeviceId',
      title: 'Reset Device ID',
      subtitle: 'Reset the CI 360 device ID',
      onPress: async () => {
        CI360SDK.resetDeviceId();
        showToast('Device ID reset');
      },
    },
    {
      id: 'detachIdentity',
      title: 'Detach Identity',
      subtitle: 'Detach the current CI 360 identity',
      navigable: true,
      onPress: () => navigation.navigate('DetachIdentity'),
    },
    {
      id: 'detachReinitialize',
      title: 'Detach & Re-Initialize',
      subtitle: 'Detach identity and initialize CI 360',
      navigable: true,
      onPress: () => navigation.navigate('DetachReinitialize'),
    },
    {
      id: 'newSession',
      title: 'New Session',
      subtitle: 'Restart SDK collection without changing identity',
      onPress: () =>
        withSavedConfig(async (tenantId, appId, tagServer) => {
          await CI360SDK.newSession(tenantId, appId, tagServer);
          showToast('New session started');
        }),
    },
    {
      id: 'spotDefinitions',
      title: 'Spot Definitions',
      subtitle: 'Edit content and search Spot IDs',
      navigable: true,
      onPress: () => navigation.navigate('SpotDefinitions'),
    },
  ];

  const featureAll: ActionRow[] = [
    {id: 'profile', title: 'Profile', subtitle: 'Associate a known identity with this visitor', navigable: true, onPress: () => navigation.navigate('Profile')},
    {id: 'events', title: 'Events', subtitle: 'Send mobile app events', navigable: true, onPress: () => navigation.navigate('EventsHub')},
    {id: 'notifications', title: 'Notifications', subtitle: 'In-app and push message inbox', navigable: true, onPress: () => navigation.navigate('Notifications')},
    {id: 'diagnostics', title: 'Diagnostics', subtitle: 'SDK values, runtime config, permissions', navigable: true, onPress: () => navigation.navigate('Diagnostics')},
    {id: 'location', title: 'Location & Geofence', subtitle: 'Start or stop CI 360 location monitoring', navigable: true, onPress: () => navigation.navigate('Location')},
  ];

  const sdkControlRows = sdkControlAll.filter((r) => enabled.has(r.id));
  const featureRows = featureAll.filter((r) => enabled.has(r.id));

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="home" title="Home Screen" />
        <Divider />
        {sdkControlRows.length === 0 && featureRows.length === 0 ? (
          <>
            <SectionLabel text="SDK Control" />
            <CardGroup>
              <CardRow title="No modules enabled" subtitle="Push a modules.json to enable one" />
            </CardGroup>
          </>
        ) : (
          <>
            {sdkControlRows.length > 0 && (
              <>
                <SectionLabel text="SDK Control" />
                <CardGroup>
                  {sdkControlRows.map((row) => (
                    <CardRow key={row.id} title={row.title} subtitle={row.subtitle} iconId={row.id} navigable={row.navigable} onPress={row.onPress} />
                  ))}
                </CardGroup>
              </>
            )}
            {featureRows.length > 0 && (
              <>
                <SectionLabel text="Features" />
                <CardGroup>
                  {featureRows.map((row) => (
                    <CardRow key={row.id} title={row.title} subtitle={row.subtitle} iconId={row.id} navigable={row.navigable} onPress={row.onPress} />
                  ))}
                </CardGroup>
              </>
            )}
          </>
        )}
      </ScreenScroll>
    </ScrollView>
  );
}
