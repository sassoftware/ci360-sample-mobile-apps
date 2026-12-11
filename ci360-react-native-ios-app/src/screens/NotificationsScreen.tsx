import React, {useState} from 'react';
import {ScrollView, Text, StyleSheet} from 'react-native';
import {Colors} from '../theme';
import * as Ci360 from 'mobile-sdk-react-native';
import {logEvent} from '../debugLog';
import {showToast} from '../toast';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, FieldRow, ButtonRow, PrimaryButton} from '../style';

// NOTE: the message inbox and notification-permission request from the Flutter reference aren't
// ported yet -- this covers device-token registration only, disclosed as a partial port.
export default function NotificationsScreen() {
  const [token, setToken] = useState('');

  const onRegister = () => {
    const trimmed = token.trim();
    if (!trimmed) {
      showToast('Device token required');
      return;
    }
    Ci360.registerForMobileMessage(trimmed);
    logEvent('success', 'Notifications', `registerForMobileMessage(${trimmed})`);
    showToast('Token registered');
  };

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="notifications" title="Notifications" />
        <Divider />
        <Text style={s.body}>
          In-app and push message inbox. Paste a device token to register it with CI 360.
        </Text>
        <SectionLabel text="Device Registration" />
        <CardGroup>
          <FieldRow label="Device token" value={token} onChangeText={setToken} />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Register token" onPress={onRegister} />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  body: {fontSize: 14, color: Colors.muted, paddingHorizontal: 24, paddingBottom: 16},
});
