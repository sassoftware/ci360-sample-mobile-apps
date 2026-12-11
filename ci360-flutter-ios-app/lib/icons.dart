import 'package:flutter/material.dart';

/// The exact codepoints the reference app uses for these icons in its own Material Icons font
/// -- ported byte-for-byte from the Android/iOS apps' Ci360Icons so all three platforms render
/// pixel-identical glyphs (same bundled material_icons_regular.otf as a custom font family).
class Ci360Icons {
  static const Map<String, int> _codepoints = {
    'home': 61703,
    'info': 58173,
    'settings': 62318,
    'config': 983640,
    'initialize': 61503,
    'disable': 61058,
    'resetDeviceId': 62086,
    'events': 58783,
    'debug': 63581,
    'profile': 58519,
    'notifications': 57685,
    'content': 61056,
    'search': 62283,
    'diagnostics': 984629,
    'location': 61843,
    'detachIdentity': 63627,
    'detachReinitialize': 62998,
    'newSession': 62293,
    'spotDefinitions': 62291,
    'serverEvents': 61284,
    'serverContent': 61280,
  };

  static const Map<String, String> _colorTokens = {
    'initialize': 'amber',
    'events': 'amber',
    'disable': 'light',
    'resetDeviceId': 'primary',
    'config': 'muted',
    'debug': 'muted',
    'profile': 'primary',
    'notifications': 'secondary',
    'content': 'purple',
    'search': 'green',
    'diagnostics': 'primary',
    'location': 'green',
    'detachIdentity': 'amber',
    'detachReinitialize': 'danger',
    'newSession': 'secondary',
    'spotDefinitions': 'green',
    'serverEvents': 'secondary',
    'serverContent': 'purple',
  };

  static String glyph(String id) {
    final codepoint = _codepoints[id];
    if (codepoint == null) throw ArgumentError('Unknown icon id: $id');
    return String.fromCharCode(codepoint);
  }

  static String colorToken(String id) => _colorTokens[id] ?? 'primary';
}

class IconGlyph extends StatelessWidget {
  final String id;
  final double size;
  final Color color;

  const IconGlyph({super.key, required this.id, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      Ci360Icons.glyph(id),
      style: TextStyle(fontFamily: 'CI360Icons', fontSize: size, color: color),
    );
  }
}
