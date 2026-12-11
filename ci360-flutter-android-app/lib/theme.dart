import 'package:flutter/material.dart';

/// Exact tokens ported from the Android/iOS apps' colors.xml / Theme.swift -- keep all three
/// platforms byte-identical.
class Ci360Colors {
  static const primary = Color(0xFF0378CD);
  static const secondary = Color(0xFF14AAF5);
  static const background = Color(0xFFF4F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFD7DEE8);
  static const text = Color(0xFF333333);
  static const muted = Color(0xFF666666);
  static const light = Color(0xFF999999);
  static const amber = Color(0xFFF59E0B);
  static const amberBg = Color(0xFFFDF1D9);
  static const danger = Color(0xFFDC3545);
  static const green = Color(0xFF10B981);
  static const purple = Color(0xFF7B61FF);

  static Color forToken(String token) {
    switch (token) {
      case 'amber':
        return amber;
      case 'muted':
        return muted;
      case 'light':
        return light;
      case 'secondary':
        return secondary;
      case 'danger':
        return danger;
      case 'green':
        return green;
      case 'purple':
        return purple;
      default:
        return primary;
    }
  }
}
