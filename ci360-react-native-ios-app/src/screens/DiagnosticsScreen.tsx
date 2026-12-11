import React, {useEffect, useState} from 'react';
import {ScrollView} from 'react-native';
import {CI360SDK} from '../sdk';
import {loadTenantConfig, TenantConfig} from '../stores';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, CardRow, ValueRow, ButtonRow, PrimaryButton} from '../style';

const EMPTY_CONFIG: TenantConfig = {tenantId: '', appId: '', tagServer: ''};

export default function DiagnosticsScreen() {
  const [values, setValues] = useState<Record<string, string>>({});
  const [config, setConfig] = useState<TenantConfig>(EMPTY_CONFIG);

  const refresh = async () => {
    setConfig(await loadTenantConfig());
    if (!CI360SDK.isInitialized()) {
      setValues({});
      return;
    }
    const [applicationVersion, tenantId, tagServer, deviceId, ci360Id, sessionId, loadId] = await Promise.all([
      CI360SDK.applicationVersion(),
      CI360SDK.tenantId(),
      CI360SDK.tagServer(),
      CI360SDK.deviceId(),
      CI360SDK.ci360Id(),
      CI360SDK.sessionId(),
      CI360SDK.loadId(),
    ]);
    setValues({
      'App Version': applicationVersion,
      'Tenant ID': tenantId,
      'Tag Server': tagServer,
      'Device ID': deviceId,
      'CI 360 ID': ci360Id,
      'Session ID': sessionId,
      'Load ID': loadId,
    });
  };

  useEffect(() => {
    refresh();
  }, []);

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="diagnostics" title="Diagnostics" />
        <Divider />
        <SectionLabel text="SDK Values" />
        {!CI360SDK.isInitialized() ? (
          <CardGroup>
            <CardRow title="Not initialized yet" subtitle="Tap Initialize CI 360 on Home first, then Refresh" />
          </CardGroup>
        ) : (
          <CardGroup>
            {Object.entries(values).map(([label, value]) => (
              <ValueRow key={label} label={label} value={value || '-'} />
            ))}
          </CardGroup>
        )}
        <SectionLabel text="Runtime Override" />
        <CardGroup>
          <ValueRow label="Gateway Host" value={config.tagServer || '-'} />
          <ValueRow label="External Tenant ID" value={config.tenantId || '-'} />
          <ValueRow label="App ID" value={config.appId || '-'} />
        </CardGroup>
        <SectionLabel text="Permissions" />
        <CardGroup>
          <ValueRow label="Fine Location" value="unavailable" />
          <ValueRow label="Coarse Location" value="unavailable" />
          <ValueRow label="Background" value="unavailable" />
        </CardGroup>
        <ButtonRow>
          <PrimaryButton label="Refresh" onPress={refresh} />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}
