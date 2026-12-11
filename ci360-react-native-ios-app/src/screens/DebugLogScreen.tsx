import React, {useEffect, useState} from 'react';
import {Alert, FlatList, Text, View, StyleSheet} from 'react-native';
import {Colors} from '../theme';
import {getLog, subscribe, clearLog, DEBUG_LEVELS, DebugLevel, LogEntry} from '../debugLog';
import {ScreenHeader, Divider, FilterChip, DebugTableRow} from '../style';

const COLOR_FOR: Record<DebugLevel, string> = {
  success: Colors.green,
  warning: Colors.amber,
  error: Colors.danger,
  info: Colors.primary,
  debug: Colors.primary,
};

export default function DebugLogScreen() {
  const [entries, setEntries] = useState<LogEntry[]>(getLog());
  const [selectedLevels, setSelectedLevels] = useState<Set<DebugLevel>>(new Set(DEBUG_LEVELS));

  useEffect(() => subscribe(() => setEntries([...getLog()])), []);

  const visible = entries.filter((e) => selectedLevels.has(e.level));
  const allActive = selectedLevels.size === DEBUG_LEVELS.length;

  const toggleLevel = (level: DebugLevel) => {
    setSelectedLevels((prev) => {
      const next = new Set(prev);
      if (next.has(level)) next.delete(level);
      else next.add(level);
      return next;
    });
  };

  return (
    <FlatList
      style={s.screen}
      data={visible}
      keyExtractor={(item) => String(item.id)}
      ListHeaderComponent={
        <>
          <ScreenHeader iconId="debug" title="Debug Log" />
          <Divider />
          <View style={s.topRow}>
            <View style={s.allChip}>
              <FilterChip
                label="ALL"
                active={allActive}
                onPress={() => setSelectedLevels(allActive ? new Set() : new Set(DEBUG_LEVELS))}
              />
            </View>
            <View style={{flex: 1}} />
            <View style={s.clearChip}>
              <FilterChip label="Clear" active={false} danger onPress={clearLog} />
            </View>
          </View>
          <View style={s.levelsRow}>
            {DEBUG_LEVELS.map((level) => (
              <View key={level} style={s.levelChip}>
                <FilterChip label={level} active={selectedLevels.has(level)} onPress={() => toggleLevel(level)} />
              </View>
            ))}
          </View>
          <View style={s.tableWrap}>
            <DebugTableRow timestamp="Timestamp" type="Type" source="Function" code="Actual Code" header />
          </View>
        </>
      }
      ListEmptyComponent={
        <Text style={s.empty}>
          {entries.length > 0 && selectedLevels.size === 0
            ? 'No filters selected. Tap ALL to show log entries.'
            : 'No log entries yet.'}
        </Text>
      }
      renderItem={({item}) => (
        <View style={s.tableWrap}>
          <DebugTableRow
            timestamp={item.time}
            type={item.level}
            source={item.source}
            code={item.message}
            typeColor={COLOR_FOR[item.level]}
            onPress={() => Alert.alert(`${item.source} | ${item.level}`, item.message)}
          />
        </View>
      )}
    />
  );
}

const s = StyleSheet.create({
  screen: {flex: 1, backgroundColor: Colors.background},
  topRow: {flexDirection: 'row', alignItems: 'center', paddingHorizontal: 24, paddingBottom: 8},
  allChip: {width: 56},
  clearChip: {width: 62},
  levelsRow: {flexDirection: 'row', paddingHorizontal: 22, paddingBottom: 12},
  levelChip: {flex: 1, paddingHorizontal: 2},
  tableWrap: {paddingHorizontal: 24},
  empty: {color: Colors.muted, padding: 16, textAlign: 'center'},
});
