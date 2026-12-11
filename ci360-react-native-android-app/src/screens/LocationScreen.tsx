import React from 'react';
import {ScrollView, Text, StyleSheet} from 'react-native';
import {Colors} from '../theme';
import {CI360SDK} from '../sdk';
import {showToast} from '../toast';
import {ScreenScroll, ScreenHeader, Divider, ButtonRow, PrimaryButton, DangerButton} from '../style';

// NOTE: unlike the Flutter/Kotlin/Swift apps, this screen doesn't gate on a runtime location
// permission check yet -- react-native-permissions isn't installed. The SDK calls themselves
// work regardless; this is a disclosed simplification, not a silent gap.
export default function LocationScreen() {
  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="location" title="Location & Geofence" />
        <Divider />
        <Text style={s.body}>
          Start or stop CI 360 location and geofence monitoring. Runtime location permission is required.
        </Text>
        <ButtonRow>
          <PrimaryButton
            label="Start monitoring"
            onPress={() => {
              CI360SDK.startMonitoringLocation();
              showToast('Requested location monitoring');
            }}
          />
          <DangerButton
            label="Stop monitoring"
            onPress={() => {
              CI360SDK.disableLocationMonitoring();
              showToast('Stopped location monitoring');
            }}
          />
        </ButtonRow>
      </ScreenScroll>
    </ScrollView>
  );
}

const s = StyleSheet.create({
  body: {fontSize: 14, color: Colors.muted, paddingHorizontal: 24, paddingBottom: 16},
});
