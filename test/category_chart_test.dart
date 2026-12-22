import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_theme.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/models/summary.dart';
import 'package:clt/views/widgets/category_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CategoryTotal _cat(int id, String name, int cents) =>
    CategoryTotal(categoryId: id, name: name, icon: 'label', totalCents: cents);

void main() {
  final totals = [_cat(1, 'Alimentação', 60000), _cat(2, 'Transporte', 30000)];

  Future<void> pump(WidgetTester tester, ThemeData theme, {VoidCallback? onOther}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Column(
            children: [
              TopCategoryHeadline(top: totals.first, totalCents: 100000),
              CategoryChart(
                totals: totals,
                totalCents: 100000,
                otherCents: 10000,
                otherCount: 3,
                onTapOther: onOther,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<Container> bars(WidgetTester tester) => tester
      .widgetList<Container>(find.byType(Container))
      .where((c) => c.constraints?.maxHeight == 10)
      .toList();

  testWidgets('maior em destaque, valores e % escritos, resto em "Outras"', (tester) async {
    var otherTaps = 0;
    await pump(tester, AppTheme.light(), onOther: () => otherTaps++);

    expect(find.textContaining('Você mais gastou com'), findsOneWidget);
    expect(find.text(Money.format(60000)), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Outras (3)'), findsOneWidget);
    expect(find.text('10%'), findsOneWidget);

    final b = bars(tester);
    expect(b, hasLength(3));
    final colors = b.map((c) => (c.decoration! as BoxDecoration).color).toList();
    expect(colors, [
      AppPalette.light.chartAccent,
      AppPalette.light.chartMuted,
      AppPalette.light.chartMuted,
    ]);
    // Comprimento relativo à maior barra.
    final widths = [for (final f in find.byWidget(b[0]).evaluate()) f.size!.width];
    final half = tester.getSize(find.byWidget(b[1])).width;
    expect(half, closeTo(widths.first / 2, 1));

    await tester.tap(find.text('Outras (3)'));
    expect(otherTaps, 1);
  });

  testWidgets('tema escuro usa as cores do gráfico escuro', (tester) async {
    await pump(tester, AppTheme.dark());
    final b = bars(tester);
    expect((b.first.decoration! as BoxDecoration).color, AppPalette.dark.chartAccent);
  });
}
