import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tipografia do mídia kit: Sora (títulos), Inter (interface), JetBrains Mono (valores).
/// Fontes empacotadas em assets/fonts (declaradas no pubspec.yaml).
///
/// Estes estilos não têm cor: nas telas use `context.text`, que aplica a cor do tema.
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
  );
  static const h2 = TextStyle(
    fontFamily: display,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );
  static const h3 = TextStyle(fontFamily: display, fontSize: 18, fontWeight: FontWeight.w600);

  static const bodyL = TextStyle(fontFamily: body, fontSize: 17, height: 1.45);
  static const bodyM = TextStyle(fontFamily: body, fontSize: 15, height: 1.45);
  static const bodyS = TextStyle(fontFamily: body, fontSize: 13, height: 1.4);
  static const label = TextStyle(
    fontFamily: body,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.2,
  );
  static const button = TextStyle(fontFamily: body, fontSize: 16, fontWeight: FontWeight.w600);

  static const moneyXL = TextStyle(
    fontFamily: mono,
    fontSize: 34,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.6,
  );
  static const moneyM = TextStyle(fontFamily: mono, fontSize: 15, fontWeight: FontWeight.w500);
  static const moneyS = TextStyle(fontFamily: mono, fontSize: 14);
}

/// Os estilos de [AppText] já com a cor do tema atual.
class AppTextStyles {
  const AppTextStyles(this.p);

  final AppPalette p;

  TextStyle get h1 => AppText.h1.copyWith(color: p.textPrimary);
  TextStyle get h2 => AppText.h2.copyWith(color: p.textPrimary);
  TextStyle get h3 => AppText.h3.copyWith(color: p.textPrimary);
  TextStyle get bodyL => AppText.bodyL.copyWith(color: p.textPrimary);
  TextStyle get bodyM => AppText.bodyM.copyWith(color: p.textPrimary);
  TextStyle get bodyS => AppText.bodyS.copyWith(color: p.textSecondary);
  TextStyle get label => AppText.label.copyWith(color: p.textMuted);
  TextStyle get moneyXL => AppText.moneyXL.copyWith(color: p.textPrimary);

  /// Valores médios e pequenos herdam a cor de quem os usa (entrada/saída).
  TextStyle get moneyM => AppText.moneyM;
  TextStyle get moneyS => AppText.moneyS;
}

extension AppTextContext on BuildContext {
  /// Estilos de texto com a cor do tema atual.
  AppTextStyles get text => AppTextStyles(palette);
}
