import 'package:clt/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

extension PumpApp on WidgetTester {
  Future<void> pumpApp(
    Widget home, {
    List<SingleChildWidget> providers = const [],
    bool dark = false,
    Size size = const Size(400, 900),
  }) async {
    view.physicalSize = size * view.devicePixelRatio;
    addTearDown(view.resetPhysicalSize);
    final app = MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: home,
    );
    await pumpWidget(providers.isEmpty ? app : MultiProvider(providers: providers, child: app));
    await pumpAndSettle();
  }
}

extension PumpPushed on WidgetTester {
  Future<void> pumpPushed(
    Widget page, {
    List<SingleChildWidget> providers = const [],
    Size size = const Size(400, 900),
  }) async {
    await pumpApp(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
      providers: providers,
      size: size,
    );
    await tap(find.text('abrir'));
    await pumpAndSettle();
  }
}
