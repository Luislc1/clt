import 'package:material_ui/material_ui.dart';

import 'package:clt/core/theme/app_text.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(text.toUpperCase(), style: context.text.label, semanticsLabel: text),
      ),
      ?trailing,
    ],
  );
}
