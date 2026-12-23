import 'package:clt/core/utils/money.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/services/draft_save_strategy.dart';
import 'package:clt/features/entries/services/draft_submission.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';

class RecurringEntryStrategy implements DraftSaveStrategy {
  const RecurringEntryStrategy(this._recurrences);

  final RecurrenceRepository _recurrences;

  @override
  bool canSave(DraftSubmission submission) =>
      submission.draft.action == DraftAction.entry &&
      !submission.isEditing &&
      submission.draft.recurrence.isRecurring;

  @override
  Future<void> save(DraftSubmission submission) async {
    await _recurrences.insert(recurrenceOf(submission));
    await _recurrences.materializeDue(submission.today);
  }

  static Recurrence recurrenceOf(DraftSubmission submission) {
    final draft = submission.draft;
    final isInstallment = draft.recurrence == RecurrenceKind.installment;
    var amount = draft.amountCents!;
    int? first;
    if (isInstallment) {
      final (each, firstAmount) = Money.splitInstallments(amount, submission.installments);
      amount = each;
      first = firstAmount == each ? null : firstAmount;
    }
    return Recurrence(
      kind: draft.recurrence,
      description: submission.description,
      place: draft.place,
      amountCents: amount,
      firstAmountCents: first,
      categoryId: submission.category!.id!,
      customCategory: submission.customCategory,
      channel: draft.channel,
      paymentMethod: draft.paymentMethod,
      billingDay: submission.billingDay,
      startDate: draft.date!,
      totalInstallments: isInstallment ? submission.installments : null,
    );
  }
}
