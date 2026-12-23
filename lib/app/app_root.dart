import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/widgets/clt_logo.dart';
import 'package:clt/features/assistant/controllers/ai_settings_controller.dart';
import 'package:clt/features/assistant/views/api_key_view.dart';
import 'package:clt/features/home/controllers/home_controller.dart';
import 'package:clt/features/home/views/home_view.dart';

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<HomeController>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AiSettingsController>();
    if (!settings.loaded) {
      return const Scaffold(body: Center(child: CltSymbol(size: 64)));
    }
    if (!settings.hasKey && !settings.onboardingDone) {
      return const ApiKeyView(isOnboarding: true);
    }
    return const HomeView();
  }
}
