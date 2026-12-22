import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/models/summary.dart';
import 'package:clt/views/widgets/category_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _food = CategoryTotal(
  categoryId: 1,
  slug: 'alimentacao',
  name: 'Alimentação',
  icon: 'restaurant',
  totalCents: 60000,
);
const _car = CategoryTotal(
  categoryId: 2,
  slug: 'transporte',
  name: 'Transporte',
  icon: 'directions_car',
  totalCents: 30000,
);

void main() {
  Future<void> pump(
    WidgetTester tester, {
    List<CategoryTotal> totals = const [_food, _car],
    ThemeData? theme,
    void Function(CategoryTotal)? onOpen,
    VoidCallback? onOther,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: CategoryBarsCard(
              totals: totals,
              totalCents: 100000,
              otherCents: 10000,
              otherCount: 3,
              onOpenCategory: onOpen,
              onOpenOther: onOther,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<BarChartRodData> rods(WidgetTester tester) => [
    for (final g in tester.widget<BarChart>(find.byType(BarChart)).data.barGroups) g.barRods.single,
  ];

  testWidgets('uma barra por categoria + "Outras", ícones embaixo e o "mais gastou"', (
    tester,
  ) async {
    await pump(tester);

    expect(rods(tester).map((r) => r.toY), [60000, 30000, 10000]);
    expect(find.byIcon(Icons.restaurant_rounded), findsNWidgets(2)); // barra + rodapé
    expect(find.byIcon(Icons.directions_car_rounded), findsOneWidget);
    expect(find.text('Você mais gastou com Alimentação'), findsOneWidget);
    expect(find.textContaining('60% das saídas'), findsOneWidget);
  });

  testWidgets('tocar no ícone mostra a categoria e esmaece as outras; de novo, volta', (
    tester,
  ) async {
    await pump(tester);
    const p = AppPalette.light;

    await tester.tap(find.byIcon(Icons.directions_car_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Transporte'), findsOneWidget);
    expect(find.textContaining('30% das saídas'), findsOneWidget);
    final colors = rods(tester).map((r) => r.color).toList();
    expect(colors[1], p.categoryColor('transporte'));
    expect(colors[0]!.a, lessThan(0.5));

    await tester.tap(find.byIcon(Icons.directions_car_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Você mais gastou com Alimentação'), findsOneWidget);
    expect(rods(tester).first.color, p.categoryColor('alimentacao'));
  });

  testWidgets('o rodapé abre a categoria mostrada; em "Outras", a lista completa', (tester) async {
    final opened = <String>[];
    var others = 0;
    await pump(tester, onOpen: (c) => opened.add(c.name), onOther: () => others++);

    await tester.tap(find.text('Você mais gastou com Alimentação'));
    expect(opened, ['Alimentação']);

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outras (3)'));
    expect(others, 1);
  });

  testWidgets('a seleção acompanha a categoria quando a ordem muda (outro mês)', (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(Icons.directions_car_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Transporte'), findsOneWidget);

    await pump(tester, totals: const [_car, _food]); // Transporte agora é a 1ª barra
    expect(find.text('Transporte'), findsOneWidget);
    final colors = rods(tester).map((r) => r.color).toList();
    expect(colors[0], AppPalette.light.categoryColor('transporte'));
    expect(colors[1]!.a, lessThan(0.5));

    await pump(tester, totals: const [_food]); // Transporte saiu do gráfico
    expect(find.text('Você mais gastou com Alimentação'), findsOneWidget);
  });

  testWidgets('a cor segue a categoria, não a posição no ranking', (tester) async {
    await pump(tester, totals: const [_car, _food]);
    const p = AppPalette.light;
    final colors = rods(tester).map((r) => r.color).toList();
    expect(colors[0], p.categoryColor('transporte'));
    expect(colors[1], p.categoryColor('alimentacao'));
    expect(colors[2], p.chartOther);
  });

  test('uma cor por categoria padrão; Outro e criadas em cinza; passos do escuro', () {
    const l = AppPalette.light;
    const d = AppPalette.dark;
    expect(l.chartSeries, hasLength(AppPalette.chartSeriesSlugs.length));
    expect(d.chartSeries, hasLength(AppPalette.chartSeriesSlugs.length));
    expect(l.chartSeries.toSet(), hasLength(l.chartSeries.length)); // todas diferentes
    expect(d.chartSeries.toSet(), hasLength(d.chartSeries.length));
    expect(l.categoryColor('alimentacao'), isNot(l.categoryColor('mercado')));
    expect(l.categoryColor('outro'), l.chartOther);
    expect(l.categoryColor('minha_categoria'), l.chartOther);
    expect(l.categoryColor(null), l.chartOther);
    expect(d.categoryColor('transporte'), isNot(l.categoryColor('transporte')));
    expect(percentOfTotal(3, 1000), '<1%');
    expect(percentOfTotal(0, 0), '0%');
  });

  testWidgets('desenha no tema escuro', (tester) async {
    await pump(tester, theme: AppTheme.dark());
    expect(rods(tester).first.color, AppPalette.dark.categoryColor('alimentacao'));
  });
}
