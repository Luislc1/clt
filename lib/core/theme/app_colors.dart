import 'package:material_ui/material_ui.dart';

/// Cores fixas da marca, iguais nos dois temas (docs/midia-kit/tokens.json).
/// Use direto só para desenhar a moeda e o ícone; telas usam `context.palette`.
class AppColors {
  AppColors._();

  // Ícone do app: moeda amarela sobre fundo verde
  static const brandGreen = Color(0xFF13924C);
  static const brandGreenDeep = Color(0xFF0B6B37);

  // Moeda
  static const gold = Color(0xFFF7C843);
  static const goldLight = Color(0xFFFFE28A);
  static const goldDeep = Color(0xFFC98A12); // aro e cifrão

  // Fundos das telas de abertura nativas
  static const splashLight = Color(0xFFFFFFFF);
  static const splashDark = Color(0xFF06110C);
}

/// Cores que mudam com o tema claro (padrão) ou escuro. Pegue com `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.record,
    required this.onRecord,
    required this.income,
    required this.expense,
    required this.danger,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassFillFaint,
    required this.glassBorder,
    required this.glassHighlight,
    required this.divider,
    required this.shade,
    required this.chartSeries,
    required this.chartOther,
    required this.chartArtTop,
    required this.chartArtBottom,
    required this.chartArtWedge,
    required this.chartArtLine,
    required this.chartArtNode,
  });

  /// Fundo das telas.
  final Color background;

  /// Folhas (bottom sheets) e diálogos.
  final Color surface;

  /// Fundo de ícones de categoria, trilhos de barra, card de confirmação.
  final Color surfaceRaised;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// Preenchimento de ação: botão principal, chip selecionado (ouro da moeda).
  final Color accent;
  final Color onAccent;

  /// Ouro legível sobre o fundo: links, ícones de categoria, avisos.
  final Color accentText;

  /// Botão de voz (vermelho = gravar) e o ícone sobre ele.
  final Color record;
  final Color onRecord;

  /// Só em valores.
  final Color income;
  final Color expense;
  final Color danger;

  // Vidro e linhas
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassFillFaint;
  final Color glassBorder;
  final Color glassHighlight;
  final Color divider;

  /// Pílulas dentro do cartão de saldo.
  final Color shade;

  /// Gráfico de categorias: uma cor fixa por categoria padrão, na ordem de
  /// [chartSeriesSlugs]. Escolhidas para afastar ao máximo as cores entre si (pior par:
  /// ΔE 12 no claro e 9 no escuro); com 13 cores nenhuma paleta separa todas para
  /// daltônicos, então o ícone embaixo da barra e a legenda identificam a categoria.
  final List<Color> chartSeries;

  /// "Outro", categorias criadas e a barra "Outras".
  final Color chartOther;

  /// Arte do gráfico: degradê do fundo, cunha diagonal, linhas e pontos da rede.
  final Color chartArtTop;
  final Color chartArtBottom;
  final Color chartArtWedge;
  final Color chartArtLine;
  final Color chartArtNode;

  /// Categorias com cor própria, na ordem de [chartSeries]. A cor segue a categoria,
  /// nunca a posição no ranking, para não mudar de um mês para outro.
  static const chartSeriesSlugs = [
    'transporte',
    'alimentacao',
    'lazer',
    'educacao',
    'cuidados_pessoais',
    'assinaturas',
    'moradia',
    'saude',
    'mercado',
    'contas_casa',
    'compras_online',
    'vestuario',
    'pets',
  ];

  /// Cor fixa da categoria no gráfico. Outro e categorias criadas: [chartOther].
  Color categoryColor(String? slug) {
    final i = chartSeriesSlugs.indexOf(slug ?? '');
    return i < 0 ? chartOther : chartSeries[i];
  }

  /// Claro (padrão): branco, texto verde-quase-preto, ouro escuro para texto.
  /// Contraste ≥ 4,5:1 sobre branco e sobre `surfaceRaised` para todo texto.
  static const light = AppPalette(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF2F5F3),
    textPrimary: Color(0xFF0E1B14),
    textSecondary: Color(0xFF46544C),
    textMuted: Color(0xFF5C6B63),
    accent: AppColors.gold,
    onAccent: Color(0xFF1B1300),
    accentText: Color(0xFF8A5A00),
    record: Color(0xFFD92D20),
    onRecord: Color(0xFFFFFFFF),
    income: Color(0xFF0E7A43),
    expense: Color(0xFFC2410C),
    danger: Color(0xFFC62828),
    glassFill: Color(0x0A0E1B14), // texto 4%
    glassFillStrong: Color(0x1413924C), // verde da marca 8%
    glassFillFaint: Color(0x0513924C), // verde da marca 2%
    glassBorder: Color(0x1F0E1B14), // texto 12%
    glassHighlight: Color(0xB3FFFFFF),
    divider: Color(0x140E1B14), // texto 8%
    shade: Color(0x0D0E1B14), // texto 5%
    chartSeries: [
      Color(0xFF257DE0), // transporte · azul
      Color(0xFFF47230), // alimentação · laranja
      Color(0xFF13C2A3), // lazer · água
      Color(0xFFF2A600), // educação · amarelo
      Color(0xFFEE7FAC), // cuidados pessoais · rosa
      Color(0xFF008A17), // assinaturas · verde
      Color(0xFF6A4CE2), // moradia · violeta
      Color(0xFFE2335F), // saúde · framboesa
      Color(0xFF7CB518), // mercado · lima
      Color(0xFF0E9AA7), // contas da casa · ciano
      Color(0xFFB44FC9), // compras online · orquídea
      Color(0xFF8E3B6E), // vestuário · ameixa
      Color(0xFFB5651D), // pets · caramelo
    ],
    chartOther: Color(0xFFA3AEA8),
    chartArtTop: Color(0xFFF8FAF9),
    chartArtBottom: Color(0xFFEDF2EF),
    chartArtWedge: Color(0xFFE4EBE7),
    chartArtLine: Color(0xE6FFFFFF), // branco 90%
    chartArtNode: Color(0xFFFFFFFF),
  );

  /// Escuro: o verde-noite original do mídia kit.
  static const dark = AppPalette(
    background: Color(0xFF06110C),
    surface: Color(0xFF0D1A14),
    surfaceRaised: Color(0xFF16261E),
    textPrimary: Color(0xFFF3F6F4),
    textSecondary: Color(0xFFA6B3AC),
    textMuted: Color(0xFF8C9A93),
    accent: AppColors.gold,
    onAccent: Color(0xFF06110C),
    accentText: AppColors.gold,
    record: Color(0xFFE5484D),
    onRecord: Color(0xFFFFFFFF),
    income: Color(0xFF6FD3A8),
    expense: Color(0xFFFF8A6B),
    danger: Color(0xFFFF6B6B),
    glassFill: Color(0x0FFFFFFF), // branco 6%
    glassFillStrong: Color(0x1AFFFFFF), // branco 10%
    glassFillFaint: Color(0x05FFFFFF), // branco 2%
    glassBorder: Color(0x24FFFFFF), // branco 14%
    glassHighlight: Color(0x29FFFFFF), // branco 16%
    divider: Color(0x14FFFFFF), // branco 8%
    shade: Color(0x61000000), // preto 38%
    chartSeries: [
      Color(0xFF338CED),
      Color(0xFFE76624),
      Color(0xFF00B697),
      Color(0xFFCA9000),
      Color(0xFFDF729F),
      Color(0xFF0AAC23),
      Color(0xFF9887EF),
      Color(0xFFE73963),
      Color(0xFF87AB00),
      Color(0xFF0E9AA7),
      Color(0xFFB954CE),
      Color(0xFFB55E92),
      Color(0xFFA86B3C),
    ],
    chartOther: Color(0xFF5E6E66),
    chartArtTop: Color(0xFF15251D),
    chartArtBottom: Color(0xFF0E1A14),
    chartArtWedge: Color(0xFF0B1611),
    chartArtLine: Color(0x1FFFFFFF), // branco 12%
    chartArtNode: Color(0x47FFFFFF), // branco 28%
  );

  List<Color> get _all => [
    background,
    surface,
    surfaceRaised,
    textPrimary,
    textSecondary,
    textMuted,
    accent,
    onAccent,
    accentText,
    record,
    onRecord,
    income,
    expense,
    danger,
    glassFill,
    glassFillStrong,
    glassFillFaint,
    glassBorder,
    glassHighlight,
    divider,
    shade,
    chartOther,
    chartArtTop,
    chartArtBottom,
    chartArtWedge,
    chartArtLine,
    chartArtNode,
  ];

  static AppPalette _fromList(List<Color> c, List<Color> series) => AppPalette(
    background: c[0],
    surface: c[1],
    surfaceRaised: c[2],
    textPrimary: c[3],
    textSecondary: c[4],
    textMuted: c[5],
    accent: c[6],
    onAccent: c[7],
    accentText: c[8],
    record: c[9],
    onRecord: c[10],
    income: c[11],
    expense: c[12],
    danger: c[13],
    glassFill: c[14],
    glassFillStrong: c[15],
    glassFillFaint: c[16],
    glassBorder: c[17],
    glassHighlight: c[18],
    divider: c[19],
    shade: c[20],
    chartSeries: series,
    chartOther: c[21],
    chartArtTop: c[22],
    chartArtBottom: c[23],
    chartArtWedge: c[24],
    chartArtLine: c[25],
    chartArtNode: c[26],
  );

  @override
  AppPalette copyWith() => this;

  /// Transição suave ao trocar de tema.
  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    final a = _all;
    final b = other._all;
    return _fromList(
      [for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!],
      [
        for (var i = 0; i < chartSeries.length; i++)
          Color.lerp(chartSeries[i], other.chartSeries[i], t)!,
      ],
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// Cores do tema atual (extensão do `ThemeData`, montada em `AppTheme`).
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
