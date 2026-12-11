import React from 'react';
import {Platform, Text, TextStyle} from 'react-native';

// Android resolves custom fonts by asset filename; iOS resolves by the font's own embedded
// PostScript name (confirmed via CGFont.postScriptName -- "MaterialIcons-Regular", not the
// filename "material_icons_regular"), same distinction the Swift app's IconFont already handles.
const FONT_FAMILY = Platform.OS === 'ios' ? 'MaterialIcons-Regular' : 'material_icons_regular';

// The exact codepoints the reference app uses for these icons in its own Material Icons font --
// ported byte-for-byte from the Android/iOS/Flutter apps' Ci360Icons so all platforms render
// pixel-identical glyphs (same bundled material_icons_regular.otf as a custom font family).
const CODEPOINTS: Record<string, number> = {
  home: 61703,
  info: 58173,
  settings: 62318,
  config: 983640,
  initialize: 61503,
  disable: 61058,
  resetDeviceId: 62086,
  events: 58783,
  debug: 63581,
  profile: 58519,
  notifications: 57685,
  content: 61056,
  search: 62283,
  diagnostics: 984629,
  location: 61843,
  detachIdentity: 63627,
  detachReinitialize: 62998,
  newSession: 62293,
  spotDefinitions: 62291,
  serverEvents: 61284,
  serverContent: 61280,
};

const COLOR_TOKENS: Record<string, string> = {
  initialize: 'amber',
  events: 'amber',
  disable: 'light',
  resetDeviceId: 'primary',
  config: 'muted',
  debug: 'muted',
  profile: 'primary',
  notifications: 'secondary',
  content: 'purple',
  search: 'green',
  diagnostics: 'primary',
  location: 'green',
  detachIdentity: 'amber',
  detachReinitialize: 'danger',
  newSession: 'secondary',
  spotDefinitions: 'green',
  serverEvents: 'secondary',
  serverContent: 'purple',
};

export function glyph(id: string): string {
  const codepoint = CODEPOINTS[id];
  if (codepoint == null) throw new Error(`Unknown icon id: ${id}`);
  return String.fromCodePoint(codepoint);
}

export function colorToken(id: string): string {
  return COLOR_TOKENS[id] ?? 'primary';
}

export function IconGlyph({id, size, color}: {id: string; size: number; color: string}) {
  const style: TextStyle = {fontFamily: FONT_FAMILY, fontSize: size, color};
  return <Text style={style}>{glyph(id)}</Text>;
}
