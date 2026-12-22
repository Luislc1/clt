import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Itens da barra inferior. O microfone fica no meio ("Voz no centro").
enum NavItem { home, fixed, reserve, settings }

/// Barra inferior: Início, Fixos, microfone, Reserva e Ajustes.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current, required this.onSelect, required this.mic});

  final NavItem current;
  final ValueChanged<NavItem> onSelect;

  /// O botão de voz, desenhado acima da barra.
  final Widget mic;

  static const _barHeight = 60.0;

  /// Quanto o microfone sobe acima da barra.
  static const _micRise = 22.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottom = MediaQuery.paddingOf(context).bottom;
    Widget item(NavItem i, IconData icon, IconData activeIcon, String label) => Expanded(
      child: _NavButton(
        icon: icon,
        filledIcon: activeIcon,
        label: label,
        active: current == i,
        onTap: () => onSelect(i),
      ),
    );
    return SizedBox(
      height: _barHeight + bottom + _micRise,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            top: _micRise,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.navFill,
                border: Border(top: BorderSide(color: p.navBorder)),
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottom),
                child: Row(
                  children: [
                    item(NavItem.home, Icons.home_outlined, Icons.home, 'Início'),
                    item(
                      NavItem.fixed,
                      Icons.calendar_today_outlined,
                      Icons.calendar_today,
                      'Fixos',
                    ),
                    const SizedBox(width: 88),
                    item(NavItem.reserve, Icons.savings_outlined, Icons.savings, 'Reserva'),
                    item(NavItem.settings, Icons.tune_rounded, Icons.tune_rounded, 'Ajustes'),
                  ],
                ),
              ),
            ),
          ),
          Positioned(top: 0, child: mic),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.filledIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;

  /// Versão cheia do ícone: a aba ativa fica preenchida de amarelo (com o
  /// contorno em tinta no tema claro), como no kit.
  final IconData filledIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = active ? p.navActive : p.navInactive;
    return Semantics(
      button: true,
      selected: active,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (active)
              Stack(
                alignment: Alignment.center,
                children: [
                  Icon(filledIcon, size: 22, color: AppColors.gold),
                  if (Theme.of(context).brightness == Brightness.light)
                    Icon(icon, size: 22, color: color),
                ],
              )
            else
              Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppText.bodyS.copyWith(
                fontSize: 11,
                color: color,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}
