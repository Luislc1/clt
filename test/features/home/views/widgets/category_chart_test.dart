import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/features/categories/views/category_icon.dart';
import 'package:clt/features/home/models/category_total.dart';
import 'package:clt/features/home/views/widgets/category_chart.dart';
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

final _foodIcon = categoryIconData('restaurant');
final _carIcon = categoryIconData('directions_car');
const _light = AppPalette.light;

void main() {
  late List<String> opened;
  late int othersOpened;

  Future<void> pumpChart(
    WidgetTester tester, {
    List<CategoryTotal> totals = const [_food, _car],
    ThemeData? theme,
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
              onOpenCategory: (category) => opened.add(category.name),
              onOpenOther: () => othersOpened++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<BarChartRodData> rods(WidgetTester tester) => [
    for (final group in tester.widget<BarChart>(find.byType(BarChart)).data.barGroups)
      group.barRods.single,
  ];

  setUp(() {
    opened = [];
    othersOpened = 0;
  });

  group('CategoryBarsCard', () {
    testWidgets('desenha uma barra por categoria e uma para "Outras"', (tester) async {
      // Arrange
      const totals = [_food, _car];

      // Act
      await pumpChart(tester, totals: totals);

      // Assert
      expect(rods(tester).map((r) => r.toY), [60000, 30000, 10000]);
      expect(find.byIcon(_foodIcon), findsNWidgets(2));
      expect(find.byIcon(_carIcon), findsOneWidget);
    });

    testWidgets('destaca a categoria em que mais gastou', (tester) async {
      // Arrange
      const totals = [_food, _car];

      // Act
      await pumpChart(tester, totals: totals);

      // Assert
      expect(find.text('Você mais gastou com Alimentação'), findsOneWidget);
      expect(find.textContaining('60% das saídas'), findsOneWidget);
    });

    testWidgets('tocar no ícone mostra a categoria e esmaece as outras', (tester) async {
      // Arrange
      await pumpChart(tester);

      // Act
      await tester.tap(find.byIcon(_carIcon));
      await tester.pumpAndSettle();

      // Assert
      final colors = rods(tester).map((r) => r.color).toList();
      expect(find.text('Transporte'), findsOneWidget);
      expect(find.textContaining('30% das saídas'), findsOneWidget);
      expect(colors[1], _light.categoryColor('transporte'));
      expect(colors[0]!.a, lessThan(0.5));
    });

    testWidgets('tocar de novo no ícone volta ao destaque inicial', (tester) async {
      // Arrange
      await pumpChart(tester);
      await tester.tap(find.byIcon(_carIcon));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byIcon(_carIcon).first);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Você mais gastou com Alimentação'), findsOneWidget);
      expect(rods(tester).first.color, _light.categoryColor('alimentacao'));
    });

    testWidgets('o rodapé abre a categoria mostrada', (tester) async {
      // Arrange
      await pumpChart(tester);

      // Act
      await tester.tap(find.text('Você mais gastou com Alimentação'));

      // Assert
      expect(opened, ['Alimentação']);
    });

    testWidgets('em "Outras", o rodapé abre a lista completa', (tester) async {
      // Arrange
      await pumpChart(tester);
      await tester.tap(find.byIcon(Icons.more_horiz_rounded));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text('Outras (3)'));

      // Assert
      expect(othersOpened, 1);
    });

    testWidgets('a seleção acompanha a categoria quando a ordem muda', (tester) async {
      // Arrange
      await pumpChart(tester);
      await tester.tap(find.byIcon(_carIcon));
      await tester.pumpAndSettle();

      // Act
      await pumpChart(tester, totals: const [_car, _food]);

      // Assert
      final colors = rods(tester).map((r) => r.color).toList();
      expect(find.text('Transporte'), findsOneWidget);
      expect(colors[0], _light.categoryColor('transporte'));
      expect(colors[1]!.a, lessThan(0.5));
    });

    testWidgets('categoria selecionada que some volta ao destaque inicial', (tester) async {
      // Arrange
      await pumpChart(tester);
      await tester.tap(find.byIcon(_carIcon));
      await tester.pumpAndSettle();

      // Act
      await pumpChart(tester, totals: const [_food]);

      // Assert
      expect(find.text('Você mais gastou com Alimentação'), findsOneWidget);
    });

    testWidgets('a cor segue a categoria, não a posição no ranking', (tester) async {
      // Arrange
      const totals = [_car, _food];

      // Act
      await pumpChart(tester, totals: totals);

      // Assert
      final colors = rods(tester).map((r) => r.color).toList();
      expect(colors[0], _light.categoryColor('transporte'));
      expect(colors[1], _light.categoryColor('alimentacao'));
      expect(colors[2], _light.chartOther);
    });

    testWidgets('usa a paleta escura no tema escuro', (tester) async {
      // Arrange
      final theme = AppTheme.dark();

      // Act
      await pumpChart(tester, theme: theme);

      // Assert
      expect(rods(tester).first.color, AppPalette.dark.categoryColor('alimentacao'));
    });
  });
}
