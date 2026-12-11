import React, {useCallback, useState} from 'react';
import {Platform, ScrollView} from 'react-native';
import {useFocusEffect} from '@react-navigation/native';
import {ScreenScroll, ScreenHeader, Divider, SectionLabel, CardGroup, ValueRow} from '../style';
import {CI360SDK} from '../sdk';
import {loadTenantConfig, TenantConfig} from '../stores';

const EMPTY_CONFIG: TenantConfig = {tenantId: '', appId: '', tagServer: ''};

// SASCollector has no runtime SDK-version getter on Android; iOS does ([SASCollector
// sdkVersion]). RN was previously on older vendored builds than native/Flutter (1.85.0/1.70.0
// vs. 1.90.1/1.81.0) -- realigned by swapping in the same SASCollector.jar / xcframework native
// and Flutter use (mobile-sdk-react-native/android/libs, mobile-sdk-react-native/ios). Needs
// updating by hand again if the vendored SASCollector is upgraded in only one place later.
const SDK_VERSION = Platform.select({ios: '1.81.0', default: '1.90.1'});

export default function InfoScreen() {
  const [deviceId, setDeviceId] = useState('Unavailable');
  const [config, setConfig] = useState<TenantConfig>(EMPTY_CONFIG);

  useFocusEffect(
    useCallback(() => {
      loadTenantConfig().then(setConfig);
      if (!CI360SDK.isInitialized()) return;
      CI360SDK.deviceId().then((value) => {
        if (value && value.trim()) setDeviceId(value.trim());
      });
    }, []),
  );

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="info" title="Info" />
        <Divider />
        <SectionLabel text="Application" />
        <CardGroup>
          <ValueRow label="Application" value="CI 360 Sample Mobile App" />
          <ValueRow label="SDK Version" value={SDK_VERSION} />
          <ValueRow label="Tenant ID" value={config.tenantId || '-'} />
          <ValueRow label="App ID" value={config.appId || '-'} />
          <ValueRow label="Tag Server" value={config.tagServer || '-'} />
          <ValueRow label="Device ID" value={deviceId} />
        </CardGroup>
      </ScreenScroll>
    </ScrollView>
  );
}
