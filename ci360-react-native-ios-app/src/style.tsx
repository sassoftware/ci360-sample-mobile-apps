import React, {useEffect, useRef, useState} from 'react';
import {Animated, View, Text, Pressable, TextInput, StyleSheet} from 'react-native';
import {Colors, forToken, tint} from './theme';
import {IconGlyph, colorToken} from './icons';
import {subscribeToast} from './toastState';

export function CardGroup({children}: {children: React.ReactNode}) {
  const rows = React.Children.toArray(children);
  return (
    <View style={s.cardGroupWrap}>
      <View style={s.cardGroup}>
        {rows.map((child, i) => (
          <React.Fragment key={i}>
            {i > 0 && <View style={s.rowDivider} />}
            {child}
          </React.Fragment>
        ))}
      </View>
    </View>
  );
}

export function CardRow({
  title,
  subtitle,
  navigable,
  iconId,
  onPress,
}: {
  title: string;
  subtitle?: string;
  navigable?: boolean;
  iconId?: string;
  onPress?: () => void;
}) {
  const badgeColor = iconId ? forToken(colorToken(iconId)) : Colors.primary;
  return (
    <Pressable onPress={onPress} style={s.row}>
      {iconId && (
        <View style={[s.iconBadge, {backgroundColor: tint(badgeColor, 0.12)}]}>
          <IconGlyph id={iconId} size={18} color={badgeColor} />
        </View>
      )}
      <View style={s.rowTextWrap}>
        <Text style={s.rowTitle}>{title}</Text>
        {!!subtitle && <Text style={s.rowSubtitle}>{subtitle}</Text>}
      </View>
      {navigable && <Text style={s.chevron}>{'›'}</Text>}
    </Pressable>
  );
}

export function ValueRow({label, value}: {label: string; value: string}) {
  return (
    <View style={s.valueRow}>
      <Text style={s.valueLabel}>{label}</Text>
      <Text style={s.valueText} selectable>{value}</Text>
    </View>
  );
}

export function FieldRow({
  label,
  value,
  onChangeText,
  secure,
}: {
  label: string;
  value: string;
  onChangeText: (text: string) => void;
  secure?: boolean;
}) {
  return (
    <View style={s.fieldRow}>
      <Text style={s.fieldLabel}>{label}</Text>
      <TextInput
        style={s.fieldInput}
        value={value}
        onChangeText={onChangeText}
        secureTextEntry={secure}
        autoCapitalize="none"
      />
      <View style={s.fieldUnderline} />
    </View>
  );
}

export function ScreenHeader({iconId, title}: {iconId: string; title: string}) {
  return (
    <View style={s.header}>
      <View style={s.headerBadge}>
        <IconGlyph id={iconId} size={22} color={Colors.primary} />
      </View>
      <Text style={s.headerTitle}>{title}</Text>
    </View>
  );
}

export function Divider() {
  return <View style={s.divider} />;
}

export function SectionLabel({text}: {text: string}) {
  return <Text style={s.sectionLabel}>{text.toUpperCase()}</Text>;
}

// iOS-only bubble overlay (black 84%-opacity capsule, bottom-anchored, 2s auto-dismiss, 180ms
// fade) -- matches the native Swift app's ToastOverlay/FeedbackStore exactly. Android uses the
// real android.widget.Toast instead (see toast.ts), so this is never mounted there.
export function ToastOverlay() {
  const [displayed, setDisplayed] = useState<string | null>(null);
  const opacity = useRef(new Animated.Value(0)).current;

  useEffect(
    () =>
      subscribeToast((message) => {
        if (message) {
          setDisplayed(message);
          Animated.timing(opacity, {toValue: 1, duration: 180, useNativeDriver: true}).start();
        } else {
          Animated.timing(opacity, {toValue: 0, duration: 180, useNativeDriver: true}).start(() => setDisplayed(null));
        }
      }),
    [opacity],
  );

  if (!displayed) return null;
  return (
    <View pointerEvents="none" style={s.toastWrap}>
      <Animated.View style={[s.toastBubble, {opacity}]}>
        <Text style={s.toastText}>{displayed}</Text>
      </Animated.View>
    </View>
  );
}

export function ScreenScroll({children}: {children: React.ReactNode}) {
  return <View style={s.screen}>{children}</View>;
}

export function ButtonRow({children}: {children: React.ReactNode}) {
  return <View style={s.buttonRow}>{children}</View>;
}

export function PrimaryButton({label, onPress}: {label: string; onPress: () => void}) {
  return (
    <Pressable style={[s.button, {backgroundColor: Colors.primary}]} onPress={onPress}>
      <Text style={s.buttonText}>{label}</Text>
    </Pressable>
  );
}

export function DangerButton({label, onPress}: {label: string; onPress: () => void}) {
  return (
    <Pressable style={[s.button, {backgroundColor: Colors.danger}]} onPress={onPress}>
      <Text style={s.buttonText}>{label}</Text>
    </Pressable>
  );
}

export function FilterChip({
  label,
  active,
  danger,
  onPress,
}: {
  label: string;
  active: boolean;
  danger?: boolean;
  onPress: () => void;
}) {
  const color = danger ? Colors.danger : active ? Colors.primary : Colors.muted;
  return (
    <Pressable style={[s.filterChip, {borderColor: color}]} onPress={onPress}>
      <Text style={[s.filterChipText, {color}]}>{label.toUpperCase()}</Text>
    </Pressable>
  );
}

export function DebugTableRow({
  timestamp,
  type,
  source,
  code,
  header,
  typeColor,
  onPress,
}: {
  timestamp: string;
  type: string;
  source: string;
  code: string;
  header?: boolean;
  typeColor?: string;
  onPress?: () => void;
}) {
  const weight = header ? '700' : '400';
  return (
    <Pressable
      onPress={onPress}
      style={[s.debugRow, {backgroundColor: header ? '#F1F1F1' : Colors.surface}]}>
      <Text style={[s.debugCell, {width: 64, fontWeight: weight}]} numberOfLines={1}>{timestamp}</Text>
      <Text style={[s.debugCell, {width: 56, fontWeight: weight, color: header ? Colors.text : (typeColor ?? Colors.text)}]} numberOfLines={1}>{type}</Text>
      <Text style={[s.debugCell, {width: 76, fontWeight: weight}]} numberOfLines={1}>{source}</Text>
      <Text style={[s.debugCell, s.debugCellFlex, {fontWeight: weight, color: header ? Colors.text : Colors.primary}]} numberOfLines={1}>{code}</Text>
    </Pressable>
  );
}

const s = StyleSheet.create({
  screen: {flex: 1, backgroundColor: Colors.background},
  header: {flexDirection: 'row', alignItems: 'center', padding: 24, paddingBottom: 20},
  headerBadge: {
    width: 48,
    height: 48,
    backgroundColor: '#E3F0FB',
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 16,
  },
  headerTitle: {fontSize: 22, fontWeight: '700', color: Colors.text, flexShrink: 1},
  divider: {height: 1, backgroundColor: Colors.border, marginHorizontal: 24, marginBottom: 16},
  sectionLabel: {
    fontSize: 12,
    fontWeight: '700',
    color: Colors.muted,
    letterSpacing: 0.6,
    paddingHorizontal: 24,
    paddingBottom: 8,
  },
  cardGroupWrap: {paddingHorizontal: 24, paddingBottom: 20},
  cardGroup: {
    backgroundColor: Colors.surface,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: Colors.border,
    overflow: 'hidden',
  },
  rowDivider: {height: 1, backgroundColor: Colors.border},
  row: {flexDirection: 'row', alignItems: 'center', padding: 16},
  iconBadge: {width: 40, height: 40, borderRadius: 10, alignItems: 'center', justifyContent: 'center', marginRight: 16},
  rowTextWrap: {flex: 1},
  rowTitle: {fontSize: 16, fontWeight: '700', color: Colors.text},
  rowSubtitle: {fontSize: 13, color: Colors.muted, marginTop: 2},
  chevron: {fontSize: 20, color: Colors.light, marginLeft: 8},
  valueRow: {flexDirection: 'row', justifyContent: 'space-between', paddingHorizontal: 16, paddingVertical: 14},
  valueLabel: {fontSize: 15, color: Colors.muted},
  valueText: {fontSize: 15, color: Colors.text, textAlign: 'right', flexShrink: 1, marginLeft: 8},
  fieldRow: {paddingHorizontal: 16, paddingVertical: 12},
  fieldLabel: {fontSize: 13, color: Colors.muted},
  fieldInput: {fontSize: 16, color: Colors.text, paddingVertical: 6},
  fieldUnderline: {height: 1, backgroundColor: Colors.border, marginTop: 4},
  buttonRow: {flexDirection: 'row', gap: 12, paddingHorizontal: 24, paddingBottom: 20},
  button: {flex: 1, paddingVertical: 16, borderRadius: 8, alignItems: 'center'},
  buttonText: {color: '#fff', fontSize: 15, fontWeight: '700'},
  filterChip: {borderWidth: 1, borderRadius: 6, paddingVertical: 6, alignItems: 'center'},
  filterChipText: {fontSize: 10, fontWeight: '700'},
  debugRow: {flexDirection: 'row', paddingHorizontal: 8, paddingVertical: 6},
  debugCell: {fontSize: 11, color: Colors.text, marginRight: 4},
  debugCellFlex: {flex: 1},
  toastWrap: {position: 'absolute', left: 0, right: 0, bottom: 58, alignItems: 'center'},
  toastBubble: {backgroundColor: 'rgba(0, 0, 0, 0.84)', borderRadius: 20, paddingHorizontal: 14, paddingVertical: 8},
  toastText: {color: '#fff', fontSize: 12, fontWeight: '500'},
});
