import React, {useEffect, useState} from 'react';
import {ScrollView} from 'react-native';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, FieldRow, ButtonRow, PrimaryButton, DangerButton} from '../style';
import {loadTenantConfig, saveTenantConfig} from '../stores';
import {showToast} from '../toast';
import {CI360SDK} from '../sdk';

export default function ConfigScreen() {
  const [tenantId, setTenantId] = useState('');
  const [appId, setAppId] = useState('');
  const [tagServer, setTagServer] = useState('');

  useEffect(() => {
    loadTenantConfig().then((c) => {
      setTenantId(c.tenantId);
      setAppId(c.appId);
      setTagServer(c.tagServer);
    });
  }, []);

  const onSave = async () => {
    const config = {tenantId: tenantId.trim(), appId: appId.trim(), tagServer: tagServer.trim()};
    await saveTenantConfig(config);
    try {
      await CI360SDK.initialize(config.tenantId, config.appId, config.tagServer);
      showToast('Saved and applied');
    } catch (error) {
      showToast(`Saved, but apply failed: ${error}`);
    }
  };

  const onClear = async () => {
    await saveTenantConfig({tenantId: '', appId: '', tagServer: ''});
    setTenantId('');
    setAppId('');
    setTagServer('');
    showToast('Tenant cleared');
  };

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="config" title="App Configuration" />
        <Divider />
        <SectionLabel text="App Configuration" />
        <CardGroup>
          <FieldRow label="Tenant ID" value={tenantId} onChangeText={setTenantId} />
          <FieldRow label="App ID" value={appId} onChangeText={setAppId} />
          <FieldRow label="Tag Server" value={tagServer} onChangeText={setTagServer} />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Save" onPress={onSave} />
          <DangerButton label="Clear" onPress={onClear} />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}
