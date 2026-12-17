import 'package:flutter/material.dart';

/// April Farm design tokens.
///
/// Diluted colour rule (Bryanna, 17 Dec 2026): never use plain bold
/// orange at full strength everywhere. Full-strength colour is only
/// for tiny accents. Cards, chips and buttons use soft tints,
/// gradients and cream/peach tones so the app feels premium.
class AppColors {
  static const Color background = Color(0xFF111512);
  static const Color cardSurface = Color(0xFF1B211D);
  static const Color cardSurfaceSoft = Color(0xFF232B25);

  // Orange family, diluted.
  static const Color primaryOrange = Color(0xFFE86A17);
  static const Color orangeSoft = Color(0xFFF2A65A);
  static const Color orangePale = Color(0xFFF6C89F);
  static const Color peachTint = Color(0xFF3A2A1E);
  static const Color cream = Color(0xFFF7EFE3);

  // Green family, diluted.
  static const Color deepGreen = Color(0xFF14532D);
  static const Color greenSoft = Color(0xFF4C956C);
  static const Color greenPale = Color(0xFFA7C4A0);
  static const Color greenTint = Color(0xFF1E3328);

  static const Color amber = Color(0xFFE9B44C);
  static const Color sky = Color(0xFF7FB6C9);
  static const Color violet = Color(0xFFB8A9D9);
  static const Color pink = Color(0xFFE8A2B8);

  static const Color textPrimary = Color(0xFFF7EFE3);
  static const Color textSecondary = Color(0xFFB9B3A4);
  static const Color statusGreen = Color(0xFF7FB069);
  static const Color statusRed = Color(0xFFE07A5F);

  static const LinearGradient heroGreen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2D6A4F), Color(0xFF1B4332), Color(0xFF0B2E1B)],
  );

  static const LinearGradient warmSunset = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF2A65A), Color(0xFFE86A17), Color(0xFFB44A12)],
  );

  static const LinearGradient softCard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF252E27), Color(0xFF1B211D)],
  );
}
