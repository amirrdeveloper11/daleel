import 'package:flutter/material.dart';

/// Central colour tokens for the Damascus Edition.
///
/// Surfaces are deep navy/teal; brass and copper provide accents; ivory is the
/// light-theme ground. Team colours are chosen to stay distinguishable for
/// colour-blind players (cards also carry a shape mark, see `WordCard`).
class Dm {
  const Dm._();

  // Night surfaces
  static const navy = Color(0xFF0A1620);
  static const midnight = Color(0xFF0F2230);
  static const deepTeal = Color(0xFF0F3B3A);
  static const teal = Color(0xFF155C55);
  static const emerald = Color(0xFF1F9275);

  // Metals
  static const gold = Color(0xFFD9B36C);
  static const goldDeep = Color(0xFFB88A3E);
  static const copper = Color(0xFFC0693B);

  // Light surfaces
  static const ivory = Color(0xFFF7F1E6);
  static const pearl = Color(0xFFEFE6D3);
  static const ink = Color(0xFF16201F);

  // Game semantics
  static const teamRed = Color(0xFFC0434F);
  static const teamBlue = Color(0xFF2F78B7);
  static const neutral = Color(0xFFD6C7A8);
  static const assassin = Color(0xFF16181B);
  static const danger = Color(0xFFE0675F);
  static const success = Color(0xFF4FC79B);

  static Color team(String? team) => switch (team) {
    'red' => teamRed,
    'blue' => teamBlue,
    _ => gold,
  };

  /// Gold sheen used on primary buttons and highlights.
  static const goldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE9CB8B), gold, goldDeep],
  );

  static const nightGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [midnight, navy],
  );
}

/// Spacing, radii and motion constants shared by all components.
class DmSpace {
  const DmSpace._();
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;
  static const double radiusSm = 12, radiusMd = 18, radiusLg = 26;
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 600);
}
