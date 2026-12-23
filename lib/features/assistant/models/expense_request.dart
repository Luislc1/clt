import 'package:clt/features/categories/models/entry_category.dart';

class ExpenseRequest {
  const ExpenseRequest({
    required this.transcript,
    required this.today,
    required this.categories,
    this.fixedCosts = const [],
  });

  final String transcript;
  final DateTime today;
  final List<EntryCategory> categories;
  final List<String> fixedCosts;
}
