import 'package:material_ui/material_ui.dart';

import 'package:clt/features/entries/controllers/entry_form_controller.dart';
import 'package:clt/features/entries/views/entry_pickers.dart';

class CategoryStrip extends StatelessWidget {
  const CategoryStrip({super.key, required this.controller});
  final EntryFormController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SizedBox(
      height: 86,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          for (final cat in c.categories)
            CategoryTileButton(
              category: cat,
              selected: c.selectedCategory?.slug == cat.slug,
              onTap: () => c.selectCategory(cat.slug),
            ),
        ],
      ),
    );
  }
}
