import 'package:clt/features/home/models/category_total.dart';

class SpendBreakdown {
  const SpendBreakdown(this.categories, {this.slices = 5});

  final List<CategoryTotal> categories;
  final int slices;

  int get totalCents => categories.fold(0, (sum, c) => sum + c.totalCents);

  List<CategoryTotal> get top =>
      categories.length <= slices ? categories : categories.take(slices - 1).toList();

  List<CategoryTotal> get _tail => categories.skip(top.length).toList();

  int get otherCents => _tail.fold(0, (sum, c) => sum + c.totalCents);

  int get otherCount => _tail.length;
}
