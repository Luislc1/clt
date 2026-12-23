class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.slug,
    required this.name,
    required this.icon,
    required this.totalCents,
  });
  final int categoryId;

  final String slug;
  final String name;
  final String icon;
  final int totalCents;
}
