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
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    height: 1.1,
  );

  /// Título de tela ("Custos fixos", "Lançar digitando").
  static const title = TextStyle(
    fontFamily: display,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.15,
  );

  /// Título de cartão ("Para onde foi", "Lançamentos").
  static const h2 = TextStyle(
    fontFamily: display,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  /// Título de linha ("Aluguel", "Combustível").
  static const h3 = TextStyle(fontFamily: display, fontSize: 14, fontWeight: FontWeight.w600);

  // Escala do mídia kit v2 (pt numa tela de 390): texto 15 / 13 / 12, legenda 11.
  static const bodyL = TextStyle(fontFamily: body, fontSize: 15, height: 1.4);
  static const bodyM = TextStyle(fontFamily: body, fontSize: 13, height: 1.4);
  static const bodyS = TextStyle(fontFamily: body, fontSize: 12, height: 1.35);

  /// Legenda: status ("Lançado"), rótulos da barra, nomes embaixo dos ícones.
  static const caption = TextStyle(fontFamily: body, fontSize: 11, height: 1.3);

  /// Rótulo de seção em caixa alta ("HOJE", "CATEGORIA").
  static const label = TextStyle(
    fontFamily: body,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.3,
  );
  static const button = TextStyle(fontFamily: body, fontSize: 15, fontWeight: FontWeight.w700);

  /// O número da tela ("Um número por vez"): saldo, total comprometido, reserva.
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

  /// Valor dos cartões pequenos ("1.176,66/mês", "8,4 meses").
  static const moneyL = TextStyle(fontFamily: mono, fontSize: 16, fontWeight: FontWeight.w500);

  /// Valor nas listas ("−66,68").
  static const moneyM = TextStyle(fontFamily: mono, fontSize: 14, fontWeight: FontWeight.w500);
  static const moneyS = TextStyle(fontFamily: mono, fontSize: 12.5);
}

/// Os estilos de [AppText] já com a cor do tema atual.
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

  /// Valores médios e pequenos herdam a cor de quem os usa (entrada/saída).
  TextStyle get moneyM => AppText.moneyM;
  TextStyle get moneyS => AppText.moneyS;
}

extension AppTextContext on BuildContext {
  /// Estilos de texto com a cor do tema atual.
  AppTextStyles get text => AppTextStyles(palette);
}
