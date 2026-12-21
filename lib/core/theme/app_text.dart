import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Tipografia do mídia kit: Sora (títulos), Inter (interface), JetBrains Mono (valores).
/// Fontes empacotadas em assets/fonts (declaradas no pubspec.yaml).
class AppText {
  AppText._();

  static const display = 'Sora';
  static const body = 'Inter';
  static const mono = 'JetBrainsMono';

  static const h1 = TextStyle(
    fontFamily: display,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
    height: 1.1,
    color: AppColors.textPrimary,
  );
  static const h2 = TextStyle(
    fontFamily: display,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );
  static const h3 = TextStyle(
    fontFamily: display,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const bodyL = TextStyle(
    fontFamily: body,
    fontSize: 17,
    height: 1.45,
    color: AppColors.textPrimary,
  );
  static const bodyM = TextStyle(
    fontFamily: body,
    fontSize: 15,
    height: 1.45,
    color: AppColors.textPrimary,
  );
  static const bodyS = TextStyle(
    fontFamily: body,
    fontSize: 13,
    height: 1.4,
    color: AppColors.textSecondary,
  );
  static const label = TextStyle(
    fontFamily: body,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.2,
    color: AppColors.textMuted,
  );
  static const button = TextStyle(fontFamily: body, fontSize: 16, fontWeight: FontWeight.w600);

  static const moneyXL = TextStyle(
    fontFamily: mono,
    fontSize: 34,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );
  static const moneyM = TextStyle(fontFamily: mono, fontSize: 15, fontWeight: FontWeight.w500);
  static const moneyS = TextStyle(fontFamily: mono, fontSize: 14);
}
