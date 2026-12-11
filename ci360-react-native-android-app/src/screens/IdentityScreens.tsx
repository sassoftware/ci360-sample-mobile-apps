import React from 'react';
import {ScrollView, Text, StyleSheet} from 'react-native';
import {Colors} from '../theme';
import {CI360SDK} from '../sdk';
import {loadTenantConfig} from '../stores';
import {showToast} from '../toast';
import {ScreenScroll, ScreenHeader, Divider, ButtonRow, PrimaryButton} from '../style';

function DetachScreen({reinitialize}: {reinitialize: boolean}) {
  const title = reinitialize ? 'Detach & Re-Initialize' : 'Detach Identity';
  const iconId = reinitialize ? 'detachReinitialize' : 'detachIdentity';

  const onPress = async () => {
    const config = await loadTenantConfig();
    const ok = await CI360SDK.detachIdentity({
      reinitialize,
      tenantId: config.tenantId,
      appId: config.appId,
      tagServer: config.tagServer,
    });
    const message = `${title} ${ok ? 'succeeded' : 'failed'}`;
    showToast(message);
  };

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId={iconId} title={title} />
        <Divider />
        <Text style={s.body}>{title} clears the current CI 360 identity on this device.</Text>
        <ButtonRow>
          <PrimaryButton label={title} onPress={onPress} />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}

export function DetachIdentityScreen() {
  return <DetachScreen reinitialize={false} />;
}

export function DetachReinitializeScreen() {
  return <DetachScreen reinitialize />;
}

const s = StyleSheet.create({
  body: {fontSize: 14, color: Colors.muted, paddingHorizontal: 24, paddingBottom: 16},
});
