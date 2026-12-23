import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_colors.dart';

class AppText {
  AppText._();

  static const display = 'Sora';
  static const body = 'Inter';
  static const mono = 'JetBrainsMono';

  static const h1 = TextStyle(
    fontFamily: display,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    height: 1.1,
  );

  static const title = TextStyle(
    fontFamily: display,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.15,
  );

  static const h2 = TextStyle(
    fontFamily: display,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static const h3 = TextStyle(fontFamily: display, fontSize: 14, fontWeight: FontWeight.w600);

  static const bodyL = TextStyle(fontFamily: body, fontSize: 15, height: 1.4);
  static const bodyM = TextStyle(fontFamily: body, fontSize: 13, height: 1.4);
  static const bodyS = TextStyle(fontFamily: body, fontSize: 12, height: 1.35);

  static const caption = TextStyle(fontFamily: body, fontSize: 11, height: 1.3);

  static const label = TextStyle(
    fontFamily: body,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.3,
  );
  static const button = TextStyle(fontFamily: body, fontSize: 15, fontWeight: FontWeight.w700);

  static const moneyHero = TextStyle(
    fontFamily: mono,
    fontSize: 34,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    height: 1.1,
  );
  static const moneyXL = TextStyle(
    fontFamily: mono,
    fontSize: 28,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.6,
  );

  static const moneyL = TextStyle(fontFamily: mono, fontSize: 16, fontWeight: FontWeight.w500);

  static const moneyM = TextStyle(fontFamily: mono, fontSize: 14, fontWeight: FontWeight.w500);
  static const moneyS = TextStyle(fontFamily: mono, fontSize: 12.5);
}

class AppTextStyles {
  const AppTextStyles(this.p);

  final AppPalette p;

  TextStyle get h1 => AppText.h1.copyWith(color: p.textPrimary);
  TextStyle get title => AppText.title.copyWith(color: p.textPrimary);
  TextStyle get h2 => AppText.h2.copyWith(color: p.textPrimary);
  TextStyle get h3 => AppText.h3.copyWith(color: p.textPrimary);
  TextStyle get bodyL => AppText.bodyL.copyWith(color: p.textPrimary);
  TextStyle get bodyM => AppText.bodyM.copyWith(color: p.textPrimary);
  TextStyle get bodyS => AppText.bodyS.copyWith(color: p.textSecondary);
  TextStyle get caption => AppText.caption.copyWith(color: p.textSecondary);
  TextStyle get label => AppText.label.copyWith(color: p.textMuted);
  TextStyle get moneyXL => AppText.moneyXL.copyWith(color: p.textPrimary);
  TextStyle get moneyL => AppText.moneyL.copyWith(color: p.textPrimary);

  TextStyle get moneyM => AppText.moneyM;
  TextStyle get moneyS => AppText.moneyS;
}

extension AppTextContext on BuildContext {
  AppTextStyles get text => AppTextStyles(palette);
}
