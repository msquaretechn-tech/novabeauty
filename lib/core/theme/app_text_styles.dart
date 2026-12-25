import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Headings use a serif face, body copy a clean sans, as in the Figma file.
/// Add the font files to pubspec to activate them (falls back to defaults).
class AppTextStyles {
  AppTextStyles._();

  static const headingFont = 'PlayfairDisplay';
  static const bodyFont = 'Manrope';

  static const h1 = TextStyle(
    fontFamily: headingFont,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
    height: 1.25,
  );

  static const h2 = TextStyle(
    fontFamily: headingFont,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
  );

  static const h3 = TextStyle(
    fontFamily: headingFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
  );

  static const body = TextStyle(
    fontFamily: bodyFont,
    fontSize: 13,
    color: AppColors.textBody,
    height: 1.45,
  );

  static const bodyStrong = TextStyle(
    fontFamily: bodyFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
  );

  static const bodySmall = TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    color: AppColors.textBody,
    height: 1.4,
  );

  static const caption = TextStyle(
    fontFamily: bodyFont,
    fontSize: 11,
    color: AppColors.textMuted,
  );

  static const label = TextStyle(
    fontFamily: bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: AppColors.gold,
  );

  static const price = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.gold,
  );

  static const button = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  static const buttonSmall = TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
}
