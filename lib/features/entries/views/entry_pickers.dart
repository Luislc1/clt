import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/core/theme/app_colors.dart';
import 'package:clt/core/theme/app_text.dart';
import 'package:clt/core/utils/dates.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/categories/views/category_icon.dart';
import 'package:clt/core/widgets/ui.dart';
import 'package:clt/features/entries/controllers/payment_mode.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/entries/views/widgets/payment_picker.dart';

class CategoryTileButton extends StatelessWidget {
  const CategoryTileButton({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
    this.size = 52,
  });

  final EntryCategory category;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = context.palette.tone(category.slug);
    return Semantics(
      button: true,
      selected: selected,
      label: category.name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size + 18,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.36),
                  border: Border.all(
                    color: selected ? tone.strong : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: tone.tint,
                    borderRadius: BorderRadius.circular(size * 0.3),
                  ),
                  child: Icon(categoryIconData(category.icon), color: tone.icon, size: size * 0.42),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                category.name,
                style: AppText.bodyS.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? tone.icon : context.palette.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showCategoryPicker(BuildContext context, EntryFormController c) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => ListenableBuilder(
        listenable: c,
        builder: (sheet, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Categoria', style: sheet.text.h2),
              const SizedBox(height: 18),
              Wrap(
                spacing: 4,
                runSpacing: 16,
                children: [
                  for (final cat in c.categories)
                    CategoryTileButton(
                      category: cat,
                      size: 48,
                      selected: c.selectedCategory?.slug == cat.slug,
                      onTap: () {
                        c.selectCategory(cat.slug);
                        Navigator.of(sheet).pop();
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

Future<void> pickEntryDate(BuildContext context, EntryFormController c) async {
  final today = Dates.today();
  final picked = await showDatePicker(
    context: context,
    initialDate: c.draft.date ?? today,
    firstDate: DateTime(today.year - 5),
    lastDate: DateTime(today.year + 2),
    helpText: 'Data do lançamento',
    cancelText: 'Cancelar',
    confirmText: 'OK',
  );
  if (picked != null) c.setDate(picked);
}

class PaymentNote extends StatelessWidget {
  const PaymentNote({super.key, required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return switch (c.paymentMode) {
      PaymentMode.installments => InstallmentsStepper(controller: c),
      PaymentMode.monthly => InfoBox(
        icon: Icons.autorenew_rounded,
        child: Text(
          '${c.draft.recurrence == RecurrenceKind.subscription ? 'Assinatura' : 'Conta fixa'}: '
          'lançada todo dia ${c.billingDay}, até você cancelar em Custos fixos.',
        ),
      ),
      PaymentMode.cash => const SizedBox.shrink(),
    };
  }
}
