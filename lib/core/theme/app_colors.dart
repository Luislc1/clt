import 'package:material_ui/material_ui.dart';

/// Cores fixas da marca, iguais nos dois temas (docs/midia-kit/tokens.json).
/// Use direto só para desenhar a moeda, o ícone e a tela de gravação; telas usam `context.palette`.
class AppColors {
  AppColors._();

  // Mídia kit v2
  static const ink = Color(0xFF10201A); // Tinta
  static const paper = Color(0xFFF4F6F1); // Fundo

  // Moeda
  static const gold = Color(0xFFF7C948); // Moeda
  static const goldLight = Color(0xFFFFE08A); // brilho
  static const goldDeep = Color(0xFFE9A800); // aro
  static const coinInk = Color(0xFF7A4E00); // cifrão

  // Tela de gravação: escura nos dois temas, com o brilho vermelho embaixo.
  static const voiceBackground = Color(0xFF0E1A14);
  static const voiceGlow = Color(0xFF3A1512);
  static const voiceRaised = Color(0xFF1C2722); // botão fechar, chips de dica
  static const voiceBorder = Color(0xFF2B3832);
  static const voicePill = Color(0xFF32201B); // "Ouvindo · 0:06"
  static const voiceText = Color(0xFFF4F6F1);
  static const voiceMuted = Color(0xFF9AA8A0);
  static const voiceRecord = Color(0xFFF03E3E);
  static const voiceRecordText = Color(0xFFFF8A80);
  static const voicePlace = Color(0xFF8CB6FF); // lugar destacado na transcrição

  // Fundos das telas de abertura nativas
  static const splashLight = paper;
  static const splashDark = Color(0xFF050505);
}

/// Tons de uma categoria: cor forte no gráfico, tom claro no fundo do ícone (mídia kit v2).
@immutable
class CategoryTone {
  const CategoryTone(this.strong, this.tint, this.icon);

  /// Barras, segmentos e pontos do gráfico.
  final Color strong;

  /// Fundo do ícone e do chip da categoria.
  final Color tint;

  /// Ícone e texto sobre [tint] (contraste ≥ 4,5:1).
  final Color icon;

  static CategoryTone lerp(CategoryTone a, CategoryTone b, double t) => CategoryTone(
    Color.lerp(a.strong, b.strong, t)!,
    Color.lerp(a.tint, b.tint, t)!,
    Color.lerp(a.icon, b.icon, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is CategoryTone && other.strong == strong && other.tint == tint && other.icon == icon;

  @override
  int get hashCode => Object.hash(strong, tint, icon);
}

/// Cores que mudam com o tema claro (padrão) ou escuro ("black piano").
/// Pegue com `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceDisabled,
    required this.backdrop,
    required this.cardTop,
    required this.cardBottom,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.ink,
    required this.onInk,
    required this.night,
    required this.onNight,
    required this.record,
    required this.onRecord,
    required this.income,
    required this.expense,
    required this.danger,
    required this.alertFill,
    required this.alertBorder,
    required this.alertText,
    required this.successFill,
    required this.successText,
    required this.heroTop,
    required this.heroBottom,
    required this.heroLabel,
    required this.heroText,
    required this.heroRing,
    required this.heroMini,
    required this.heroMiniBorder,
    required this.heroPill,
    required this.fixedHero,
    required this.reserveHero,
    required this.onHero,
    required this.navFill,
    required this.navBorder,
    required this.navActive,
    required this.navInactive,
    required this.chartOther,
    required this.chartArtTop,
    required this.chartArtBottom,
    required this.chartArtWedge,
    required this.chartArtLine,
    required this.chartArtNode,
    required this.tones,
  });

  /// Fundo das telas (Fundo #F4F6F1 no claro).
  final Color background;

  /// Cartões, folhas e diálogos (Superfície #FFFFFF no claro).
  final Color surface;

  /// Campos, botão secundário e trilhos sobre a superfície.
  final Color surfaceRaised;

  /// Botão desativado (que explica o que falta).
  final Color surfaceDisabled;

  /// Fundo atrás do card "Entendi assim" (onde fica o balão "Você disse").
  final Color backdrop;

  /// Cartões: degradê sutil (no escuro, o brilho de piano; no claro, liso).
  final Color cardTop;
  final Color cardBottom;

  final Color border;
  final Color divider;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// Moeda: botão principal, microfone parado, cartão do saldo.
  final Color accent;
  final Color onAccent;

  /// Ouro legível sobre o fundo: links ("Ver todos"), avisos.
  final Color accentText;

  /// Tinta: chip e segmento selecionados (no escuro, invertido).
  final Color ink;
  final Color onInk;

  /// Cartão sempre escuro ("Também dá para falar", balão do "Você disse", avisos).
  final Color night;
  final Color onNight;

  /// Vermelho: só durante a gravação.
  final Color record;
  final Color onRecord;

  /// Só em valores.
  final Color income;
  final Color expense;
  final Color danger;

  /// "Falta": campo que precisa de atenção.
  final Color alertFill;
  final Color alertBorder;
  final Color alertText;

  /// "Tudo preenchido", "Lançado".
  final Color successFill;
  final Color successText;

  /// Cartão do saldo ("Sobrou em dezembro"): ouro no claro, piano no escuro.
  final Color heroTop;
  final Color heroBottom;
  final Color heroLabel;
  final Color heroText;
  final Color heroRing;
  final Color heroMini;
  final Color heroMiniBorder;
  final Color heroPill;

  /// Cartões de destaque de Custos fixos (violeta) e Reserva (verde), texto branco.
  final Color fixedHero;
  final Color reserveHero;
  final Color onHero;

  /// Barra de navegação inferior.
  final Color navFill;
  final Color navBorder;
  final Color navActive;
  final Color navInactive;

  /// Gráfico: a barra "Outras" e categorias sem cor própria no gráfico de barras.
  final Color chartOther;

  /// Arte do gráfico de barras: degradê do fundo, cunha diagonal, linhas e pontos da rede.
  final Color chartArtTop;
  final Color chartArtBottom;
  final Color chartArtWedge;
  final Color chartArtLine;
  final Color chartArtNode;

  /// Tons das categorias, na ordem de [toneSlugs].
  final List<CategoryTone> tones;

  /// Categorias com tom próprio, na ordem de [tones]. A cor segue a categoria, nunca a
  /// posição no ranking. As 8 primeiras são as do mídia kit; as outras foram escolhidas
  /// para ficar o mais longe possível delas. Com 14 cores nem todos os pares se separam
  /// para daltônicos: o ícone e o nome sempre acompanham a cor.
  static const toneSlugs = [
    'moradia',
    'alimentacao',
    'mercado',
    'transporte',
    'assinaturas',
    'lazer',
    'pets',
    'outro',
    'contas_casa',
    'saude',
    'educacao',
    'compras_online',
    'vestuario',
    'cuidados_pessoais',
    'income',
  ];

  static const _incomeSlugs = {'salario', 'renda_extra', 'outra_receita'};

  /// Tom da categoria. Receitas usam o verde de entrada; Outro e categorias criadas, o âmbar.
  CategoryTone tone(String? slug) {
    final key = _incomeSlugs.contains(slug) ? 'income' : slug;
    final i = toneSlugs.indexOf(key ?? '');
    return tones[i < 0 ? toneSlugs.indexOf('outro') : i];
  }

  /// Cor forte da categoria (gráficos).
  Color categoryColor(String? slug) => tone(slug).strong;

  /// Claro (padrão): fundo #F4F6F1, cartões brancos, tinta #10201A e moeda #F7C948.
  /// Contraste ≥ 4,5:1 para todo texto sobre o fundo e sobre os cartões.
  static const light = AppPalette(
    background: AppColors.paper,
    surface: Color(0xFFFFFFFF),
    surfaceRaised: AppColors.paper,
    surfaceDisabled: Color(0xFFEEF1EE),
    backdrop: Color(0xFFDCE3DD),
    cardTop: Color(0xFFFFFFFF),
    cardBottom: Color(0xFFFFFFFF),
    border: Color(0xFFE6EAE3),
    divider: Color(0xFFE9EDE6),
    textPrimary: AppColors.ink,
    textSecondary: Color(0xFF4D5C54),
    textMuted: Color(0xFF5F6E66),
    accent: AppColors.gold,
    onAccent: AppColors.ink,
    accentText: Color(0xFF8A5A00),
    ink: AppColors.ink,
    onInk: Color(0xFFFFFFFF),
    night: AppColors.ink,
    onNight: AppColors.paper,
    record: Color(0xFFF03E3E),
    onRecord: Color(0xFFFFFFFF),
    income: Color(0xFF0B7A43),
    expense: Color(0xFFC2410C),
    danger: Color(0xFFC2410C),
    alertFill: Color(0xFFFFF4EC),
    alertBorder: Color(0xFFF5B48C),
    alertText: Color(0xFFB53A09),
    successFill: Color(0xFFE1F5EA),
    successText: Color(0xFF0B7A43),
    heroTop: AppColors.gold,
    heroBottom: AppColors.gold,
    heroLabel: Color(0xFF4A3500),
    heroText: AppColors.ink,
    heroRing: Color(0x40FFFFFF), // branco 25%
    heroMini: Color(0xFFFDF3D7),
    heroMiniBorder: Color(0x00FFFFFF),
    heroPill: Color(0x14000000), // preto 8% sobre o ouro
    fixedHero: Color(0xFF6C4BE3),
    reserveHero: Color(0xFF157F4E),
    onHero: Color(0xFFFFFFFF),
    navFill: Color(0xFFFFFFFF),
    navBorder: Color(0xFFE9EDE6),
    navActive: AppColors.ink,
    navInactive: Color(0xFF5F6E66),
    chartOther: Color(0xFFA3AEA8),
    chartArtTop: Color(0xFFFFFFFF),
    chartArtBottom: Color(0xFFF1F4EE),
    chartArtWedge: Color(0xFFE8EDE5),
    chartArtLine: Color(0xE6FFFFFF), // branco 90%
    chartArtNode: Color(0xFFFFFFFF),
    tones: [
      CategoryTone(Color(0xFF6C4BE3), Color(0xFFEEEAFD), Color(0xFF623ED6)), // moradia
      CategoryTone(Color(0xFFFF8A00), Color(0xFFFFF1E0), Color(0xFF944E02)), // alimentação
      CategoryTone(Color(0xFF2BB673), Color(0xFFE1F5EA), Color(0xFF077647)), // mercado
      CategoryTone(Color(0xFF2F80ED), Color(0xFFE3EEFE), Color(0xFF0B5FC3)), // transporte
      CategoryTone(Color(0xFFE64980), Color(0xFFFDE4EE), Color(0xFFB40A58)), // assinaturas
      CategoryTone(Color(0xFF12B5A6), Color(0xFFDDF5F3), Color(0xFF007369)), // lazer
      CategoryTone(Color(0xFF9B5DE5), Color(0xFFF2E9FF), Color(0xFF7A39BF)), // pets
      CategoryTone(Color(0xFFF59F00), Color(0xFFFFF1D6), Color(0xFF885708)), // outro
      CategoryTone(Color(0xFF0EA5E9), Color(0xFFE0F3FC), Color(0xFF036B99)), // contas da casa
      CategoryTone(Color(0xFFC92A2A), Color(0xFFF8E3E3), Color(0xFFB9121B)), // saúde
      CategoryTone(Color(0xFF94A800), Color(0xFFF1F4DE), Color(0xFF5E6B0A)), // educação
      CategoryTone(Color(0xFFD63FCB), Color(0xFFFAE6F8), Color(0xFFA4029C)), // compras online
      CategoryTone(Color(0xFFA0662B), Color(0xFFF3EBE3), Color(0xFF8C5415)), // vestuário
      CategoryTone(Color(0xFFF783AC), Color(0xFFFEEFF4), Color(0xFFA13662)), // cuidados pessoais
      CategoryTone(Color(0xFF12A150), Color(0xFFE1F5EA), Color(0xFF057739)), // receitas
    ],
  );

  /// Escuro, "black piano": preto, cartões com brilho de piano e detalhes em ouro.
  static const dark = AppPalette(
    background: Color(0xFF050505),
    surface: Color(0xFF141416),
    surfaceRaised: Color(0xFF1D1D20),
    surfaceDisabled: Color(0xFF1A1A1C),
    backdrop: Color(0xFF0B0B0D),
    cardTop: Color(0xFF1A1A1D),
    cardBottom: Color(0xFF0E0E10),
    border: Color(0xFF26262A),
    divider: Color(0xFF1E1E21),
    textPrimary: Color(0xFFF4F4F0),
    textSecondary: Color(0xFFA9A9A6),
    textMuted: Color(0xFF8E8E8B),
    accent: Color(0xFFF7C948),
    onAccent: AppColors.ink,
    accentText: Color(0xFFF7C948),
    ink: Color(0xFFF2F2EE),
    onInk: Color(0xFF0A0A0A),
    night: Color(0xFF17171A),
    onNight: Color(0xFFF4F4F0),
    record: Color(0xFFF03E3E),
    onRecord: Color(0xFFFFFFFF),
    income: Color(0xFF5FD39A),
    expense: Color(0xFFFF8466),
    danger: Color(0xFFFF8466),
    alertFill: Color(0xFF2A1A12),
    alertBorder: Color(0xFF6B3519),
    alertText: Color(0xFFFF9A70),
    successFill: Color(0xFF13281D),
    successText: Color(0xFF5FD39A),
    heroTop: Color(0xFF1C1C20),
    heroBottom: Color(0xFF0A0A0D),
    heroLabel: Color(0xFFF7C948),
    heroText: Color(0xFFFFFFFF),
    heroRing: Color(0x2EF7C948), // ouro 18%
    heroMini: Color(0xFF141417),
    heroMiniBorder: Color(0xFF2A2A2E),
    heroPill: Color(0x1FF7C948), // ouro 12%
    fixedHero: Color(0xFF5A3DD6),
    reserveHero: Color(0xFF106B42),
    onHero: Color(0xFFFFFFFF),
    navFill: Color(0xFF09090B),
    navBorder: Color(0xFF252529),
    navActive: Color(0xFFF7C948),
    navInactive: Color(0xFF8E8E8B),
    chartOther: Color(0xFF5E605F),
    chartArtTop: Color(0xFF1A1A1D),
    chartArtBottom: Color(0xFF0E0E10),
    chartArtWedge: Color(0xFF0A0A0B),
    chartArtLine: Color(0x1AFFFFFF), // branco 10%
    chartArtNode: Color(0x40FFFFFF), // branco 25%
    tones: [
      CategoryTone(Color(0xFF7D60F9), Color(0xFF27223F), Color(0xFFB8B4FF)),
      CategoryTone(Color(0xFFE17906), Color(0xFF392613), Color(0xFFFDA764)),
      CategoryTone(Color(0xFF27B370), Color(0xFF173126), Color(0xFF6FD79B)),
      CategoryTone(Color(0xFF2F80ED), Color(0xFF19273D), Color(0xFF96C0FC)),
      CategoryTone(Color(0xFFE64980), Color(0xFF3A1E29), Color(0xFFFD9DB6)),
      CategoryTone(Color(0xFF1FAFA1), Color(0xFF16302F), Color(0xFF67D3C5)),
      CategoryTone(Color(0xFF9B5DE5), Color(0xFF2C213B), Color(0xFFCCABFE)),
      CategoryTone(Color(0xFFCE8713), Color(0xFF352915), Color(0xFFF6AD4B)),
      CategoryTone(Color(0xFF08A4E7), Color(0xFF122E3C), Color(0xFF71C8FE)),
      CategoryTone(Color(0xFFDC3F3B), Color(0xFF381C1D), Color(0xFFFDA298)),
      CategoryTone(Color(0xFF91A415), Color(0xFF2A2E16), Color(0xFFB6C95C)),
      CategoryTone(Color(0xFFD63FCB), Color(0xFF371C37), Color(0xFFFF8EF3)),
      CategoryTone(Color(0xFFAC7137), Color(0xFF2F251C), Color(0xFFE7B181)),
      CategoryTone(Color(0xFFDF6D97), Color(0xFF39242D), Color(0xFFFF9BBC)),
      CategoryTone(Color(0xFF12A150), Color(0xFF142D20), Color(0xFF74D78F)),
    ],
  );

  List<Color> get _all => [
    background,
    surface,
    surfaceRaised,
    surfaceDisabled,
    backdrop,
    cardTop,
    cardBottom,
    border,
    divider,
    textPrimary,
    textSecondary,
    textMuted,
    accent,
    onAccent,
    accentText,
    ink,
    onInk,
    night,
    onNight,
    record,
    onRecord,
    income,
    expense,
    danger,
    alertFill,
    alertBorder,
    alertText,
    successFill,
    successText,
    heroTop,
    heroBottom,
    heroLabel,
    heroText,
    heroRing,
    heroMini,
    heroMiniBorder,
    heroPill,
    fixedHero,
    reserveHero,
    onHero,
    navFill,
    navBorder,
    navActive,
    navInactive,
    chartOther,
    chartArtTop,
    chartArtBottom,
    chartArtWedge,
    chartArtLine,
    chartArtNode,
  ];

  static AppPalette _fromList(List<Color> c, List<CategoryTone> tones) {
    var i = 0;
    Color n() => c[i++];
    return AppPalette(
      background: n(),
      surface: n(),
      surfaceRaised: n(),
      surfaceDisabled: n(),
      backdrop: n(),
      cardTop: n(),
      cardBottom: n(),
      border: n(),
      divider: n(),
      textPrimary: n(),
      textSecondary: n(),
      textMuted: n(),
      accent: n(),
      onAccent: n(),
      accentText: n(),
      ink: n(),
      onInk: n(),
      night: n(),
      onNight: n(),
      record: n(),
      onRecord: n(),
      income: n(),
      expense: n(),
      danger: n(),
      alertFill: n(),
      alertBorder: n(),
      alertText: n(),
      successFill: n(),
      successText: n(),
      heroTop: n(),
      heroBottom: n(),
      heroLabel: n(),
      heroText: n(),
      heroRing: n(),
      heroMini: n(),
      heroMiniBorder: n(),
      heroPill: n(),
      fixedHero: n(),
      reserveHero: n(),
      onHero: n(),
      navFill: n(),
      navBorder: n(),
      navActive: n(),
      navInactive: n(),
      chartOther: n(),
      chartArtTop: n(),
      chartArtBottom: n(),
      chartArtWedge: n(),
      chartArtLine: n(),
      chartArtNode: n(),
      tones: tones,
    );
  }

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
      [for (var i = 0; i < tones.length; i++) CategoryTone.lerp(tones[i], other.tones[i], t)],
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// Cores do tema atual (extensão do `ThemeData`, montada em `AppTheme`).
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
