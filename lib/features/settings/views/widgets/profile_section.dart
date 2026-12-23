import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/widgets/app_message.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/settings/controllers/profile_controller.dart';

class ProfileSection extends StatefulWidget {
  const ProfileSection({super.key});

  @override
  State<ProfileSection> createState() => _ProfileSectionState();
}

class _ProfileSectionState extends State<ProfileSection> {
  final _name = TextEditingController();
  String? _synced;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save(ProfileController profile) async {
    await profile.setUserName(_name.text);
    if (!mounted) return;
    showAppMessage(context, profile.userName == null ? 'Nome removido' : 'Nome salvo');
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    if (profile.userName != _synced) {
      _synced = profile.userName;
      _name.text = profile.userName ?? '';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Você'),
        const SizedBox(height: 10),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(profile),
          decoration: InputDecoration(
            labelText: 'Seu nome',
            helperText: 'Aparece na saudação da tela inicial. Opcional.',
            fillColor: context.palette.surface,
            suffixIcon: IconButton(
              tooltip: 'Salvar nome',
              icon: const Icon(Icons.check_rounded),
              onPressed: () => _save(profile),
            ),
          ),
        ),
      ],
    );
  }
}
