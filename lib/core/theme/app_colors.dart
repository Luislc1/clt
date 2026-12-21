import 'package:flutter/painting.dart';

/// Tokens de cor do mídia kit CLT (docs/midia-kit/tokens.json).
///
/// Fundo verde-noite, um único acento ouro (a moeda) e verde/coral só em valores.
class AppColors {
  AppColors._();

  // Base verde-noite
  static const background = Color(0xFF06110C);
  static const surface = Color(0xFF0D1A14); // folhas (bottom sheets), diálogos
  static const surfaceRaised = Color(0xFF16261E); // fundo de ícones, trilhos de barra
  static const highlight = Color(0xFF23362C);

  // Texto
  static const platinum = Color(0xFFE6ECE8);
  static const textPrimary = Color(0xFFF3F6F4);
  static const textSecondary = Color(0xFFA6B3AC);
  static const textMuted = Color(0xFF8C9A93);

  // Marca (ícone do app: moeda amarela sobre fundo verde)
  static const brandGreen = Color(0xFF13924C);
  static const brandGreenDeep = Color(0xFF0B6B37);

  // Acento único: ouro da moeda
  static const gold = Color(0xFFF7C843);
  static const goldLight = Color(0xFFFFE28A);
  static const goldDeep = Color(0xFFC98A12); // aro e cifrão da moeda

  // Semânticas (só em valores)
  static const income = Color(0xFF6FD3A8);
  static const expense = Color(0xFFFF8A6B);
  static const danger = Color(0xFFFF6B6B);

  // Vidro
  static const glassFill = Color(0x0FFFFFFF); // branco 6%
  static const glassFillStrong = Color(0x1AFFFFFF); // branco 10%
  static const glassFillFaint = Color(0x05FFFFFF); // branco 2%
  static const glassBorder = Color(0x24FFFFFF); // branco 14%
  static const glassHighlight = Color(0x29FFFFFF); // branco 16% (borda de cima)
  static const divider = Color(0x14FFFFFF); // branco 8%
  static const shade = Color(0x61000000); // preto 38% (pílulas dentro do vidro)
}
