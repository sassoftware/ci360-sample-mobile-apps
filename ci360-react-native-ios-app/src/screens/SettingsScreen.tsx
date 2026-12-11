import React from 'react';
import {ScrollView} from 'react-native';
import {useNavigation} from '@react-navigation/native';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, CardRow} from '../style';
import {showToast} from '../toast';
import {CI360SDK} from '../sdk';

export default function SettingsScreen({enabled}: {enabled: Set<string>}) {
  const navigation = useNavigation<any>();

  const sdkControlRows: {id: string; title: string; subtitle: string; iconId: string; onPress: () => void}[] = [];
  if (enabled.has('debugLog')) {
    sdkControlRows.push({
      id: 'debugLog',
      title: 'Debug Log',
      subtitle: 'View recent SDK and app activity',
      iconId: 'debug',
      onPress: () => navigation.navigate('DebugLog'),
    });
  }
  if (enabled.has('disableSdk')) {
    sdkControlRows.push({
      id: 'disableSdk',
      title: 'Disable SDK',
      subtitle: 'Turn CI 360 collection off',
      iconId: 'disable',
      onPress: () => {
        CI360SDK.shutdown();
        showToast('SDK shut down');
      },
    });
  }

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="settings" title="Settings" />
        <Divider />
        <SectionLabel text="Settings" />
        <CardGroup>
          <CardRow
            title="App Configuration"
            subtitle="Tenant ID, App ID, Tag Server"
            navigable
            onPress={() => navigation.navigate('Config')}
          />
        </CardGroup>
        {sdkControlRows.length > 0 && (
          <>
            <SectionLabel text="SDK Control" />
            <CardGroup>
              {sdkControlRows.map((row) => (
                <CardRow key={row.id} title={row.title} subtitle={row.subtitle} iconId={row.iconId} onPress={row.onPress} />
              ))}
            </CardGroup>
          </>
        )}
      </ScreenScroll>
    </ScrollView>
  );
}
