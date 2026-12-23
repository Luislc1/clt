import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/services/draft_submission.dart';

import 'test_data.dart';

DraftSubmission submissionOf(
  EntryDraft draft, {
  EntryCategory? category = TestData.market,
  String description = 'Mercado',
  int billingDay = 10,
  int installments = 2,
  int? fixedCostId,
}) => DraftSubmission(
  draft: draft,
  today: DateTime(2026, 12, 21),
  description: description,
  billingDay: billingDay,
  installments: installments,
  category: category,
  fixedCostId: fixedCostId,
);
