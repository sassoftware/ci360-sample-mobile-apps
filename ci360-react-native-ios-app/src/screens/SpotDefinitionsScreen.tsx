import React, {useState} from 'react';
import {View, Text, TextInput, Pressable, StyleSheet, ScrollView} from 'react-native';
import {Colors} from '../theme';
import {CI360SDK} from '../sdk';
import {ScreenScroll, ScreenHeader, Divider} from '../style';

// NOTE: this is a placeholder, not a port of the Flutter reference -- the real screen manages 6
// persisted spot IDs (inline/interstitial/data-only content, JSON/HTML search, server-side
// content) feeding the not-yet-built Content/Search/Server-Side screens. Disclosed, not silent.
export default function SpotDefinitionsScreen() {
  const [spotId, setSpotId] = useState('probe-spot');
  const [result, setResult] = useState('');

  return (
    <ScrollView>
      <ScreenScroll>
        <ScreenHeader iconId="spotDefinitions" title="Spot Definitions" />
        <Divider />
        <View style={styles.content}>
          <Text style={styles.label}>Spot ID</Text>
          <TextInput style={styles.field} value={spotId} onChangeText={setSpotId} autoCapitalize="none" />
          <View style={styles.buttonRow}>
            <Pressable
              style={styles.secondaryButton}
              onPress={() => {
                CI360SDK.registerSpotViewable(spotId);
                setResult('Viewable registered');
              }}>
              <Text style={styles.buttonText}>Viewable</Text>
            </Pressable>
            <Pressable
              style={styles.secondaryButton}
              onPress={() => {
                CI360SDK.registerSpotClicked(spotId);
                setResult('Clicked registered');
              }}>
              <Text style={styles.buttonText}>Clicked</Text>
            </Pressable>
          </View>
          <Pressable
            style={styles.primaryButton}
            onPress={async () => {
              try {
                const data = await CI360SDK.loadSpotData(spotId);
                setResult(data);
              } catch (e) {
                setResult(`Error: ${String(e)}`);
              }
            }}>
            <Text style={styles.buttonText}>Load Spot Data</Text>
          </Pressable>
          {result ? <Text style={styles.result} selectable>{result}</Text> : null}
        </View>
      </ScreenScroll>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  content: {paddingHorizontal: 24, paddingBottom: 24},
  label: {color: Colors.muted, marginBottom: 4},
  field: {backgroundColor: Colors.surface, borderColor: Colors.border, borderWidth: 1, borderRadius: 8, padding: 10, color: Colors.text},
  buttonRow: {flexDirection: 'row', gap: 12, marginTop: 16},
  secondaryButton: {flex: 1, backgroundColor: Colors.secondary, paddingVertical: 12, borderRadius: 8, alignItems: 'center'},
  primaryButton: {backgroundColor: Colors.primary, paddingVertical: 12, borderRadius: 8, marginTop: 12, alignItems: 'center'},
  buttonText: {color: Colors.surface, fontWeight: '600'},
  result: {marginTop: 16, color: Colors.text},
});
