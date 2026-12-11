import React, {useEffect, useState} from 'react';
import {ScrollView, Text, StyleSheet} from 'react-native';
import {Colors} from '../theme';
import {CI360SDK} from '../sdk';
import {showToast} from '../toast';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, FieldRow, ButtonRow, PrimaryButton, ValueRow} from '../style';

export default function ProfileScreen() {
  const [type, setType] = useState('customer_id');
  const [value, setValue] = useState('');
  const [deviceId, setDeviceId] = useState('-');
  const [ci360Id, setCi360Id] = useState('-');

  useEffect(() => {
    if (!CI360SDK.isInitialized()) return;
    CI360SDK.deviceId().then(setDeviceId);
    CI360SDK.ci360Id().then(setCi360Id);
  }, []);

  const onIdentify = async () => {
    const t = type.trim();
    const v = value.trim();
    if (!t || !v) {
      showToast('Identity type and value are required');
      return;
    }
    const success = await CI360SDK.identify(t, v);
    showToast(`Identity ${success ? 'succeeded' : 'failed'}: ${t}`);
  };

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="profile" title="Profile" />
        <Divider />
        <Text style={s.body}>Associate a known identity with the current CI 360 visitor.</Text>
        <SectionLabel text="Identity" />
        <CardGroup>
          <FieldRow label="Identity type" value={type} onChangeText={setType} />
          <FieldRow label="Identity value" value={value} onChangeText={setValue} />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Identify visitor" onPress={onIdentify} />
        </ButtonRow>
        <Divider />
        <SectionLabel text="Identifiers" />
        <CardGroup>
          <ValueRow label="Device ID" value={deviceId} />
          <ValueRow label="CI 360 ID" value={ci360Id} />
        </CardGroup>
      </ScreenScroll>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  body: {fontSize: 14, color: Colors.muted, paddingHorizontal: 24, paddingBottom: 16},
});
