import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/entry.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';

class DraftSubmission {
  const DraftSubmission({
    required this.draft,
    required this.today,
    required this.description,
    required this.billingDay,
    required this.installments,
    this.category,
    this.fixedCostId,
  });

  final EntryDraft draft;
  final DateTime today;
  final String description;
  final int billingDay;
  final int installments;
  final EntryCategory? category;
  final int? fixedCostId;

  bool get isEditing => draft.editingEntryId != null;

  bool get fromVoice => draft.source == EntrySource.voice && !isEditing;

  String? get customCategory => (category?.isOther ?? false) ? draft.customCategory : null;

  Entry toEntry({Entry? existing}) => Entry(
    id: draft.editingEntryId,
    type: draft.type,
    amountCents: draft.amountCents!,
    description: description,
    place: draft.place,
    date: draft.date!,
    categoryId: category!.id!,
    customCategory: customCategory,
    channel: draft.channel,
    paymentMethod: draft.paymentMethod,
    recurrenceId: existing?.recurrenceId,
    installmentNumber: existing?.installmentNumber,
    refMonth: existing?.refMonth,
    source: existing?.source ?? draft.source,
    transcript: draft.transcript,
    createdAt: existing?.createdAt,
  );
}
