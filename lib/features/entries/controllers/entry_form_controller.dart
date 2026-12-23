import 'package:flutter/foundation.dart';

import 'package:clt/core/utils/dates.dart';
import 'package:clt/core/utils/money.dart';
import 'package:clt/features/categories/data/category_repository.dart';
import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/controllers/entry_field.dart';
import 'package:clt/features/entries/controllers/payment_mode.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/entries/models/entry_draft.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/models/payment_method.dart';
import 'package:clt/features/entries/services/draft_saver.dart';
import 'package:clt/features/entries/services/draft_submission.dart';
import 'package:clt/features/investments/data/reserve_repository.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/recurrences/data/recurrence_repository.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/recurrences/services/fixed_cost_matcher.dart';

class EntryFormController extends ChangeNotifier {
  EntryFormController({
    required this.draft,
    required this._categories,
    required this._reserve,
    required this._recurrences,
    required this._saver,
    this._matcher = const FixedCostMatcher(),
  });

  final EntryDraft draft;
  final CategoryRepository _categories;
  final ReserveReader _reserve;
  final RecurrenceReader _recurrences;
  final DraftSaver _saver;
  final FixedCostMatcher _matcher;

  static const maxCreditTimes = 48;

  List<EntryCategory> _allCategories = const [];
  PaymentMethod? _cashMethod;

  bool loading = true;
  bool saving = false;
  String? errorMessage;
  int reserveTotalCents = 0;
  List<Recurrence> fixedOptions = const [];

  bool get isEditing => draft.editingEntryId != null;
  bool get fromVoice => draft.source == EntrySource.voice && !isEditing;
  bool get isManual => !fromVoice && !isEditing;
  bool get isReserve => draft.action == DraftAction.reserve;
  bool get isCancelFixed => draft.action == DraftAction.cancelFixed;

  bool get isSalary =>
      !isEditing &&
      draft.type == EntryType.income &&
      selectedCategory?.slug == EntryCategory.salary;

  List<EntryCategory> get categories => _allCategories.where((c) => c.kind == draft.type).toList();

  EntryCategory? get selectedCategory =>
      _allCategories.where((c) => c.slug == draft.categorySlug).firstOrNull;

  String? get categoryLabel {
    final category = selectedCategory;
    if (category == null) return null;
    final custom = category.isOther ? draft.customCategory : null;
    return custom == null ? category.name : '${category.name} · $custom';
  }

  ReserveMove get reserveMove => draft.reserveMove ?? ReserveMove.deposit;

  Recurrence? get selectedFixed =>
      fixedOptions.where((r) => r.id == draft.recurrenceId).firstOrNull;

  bool get showPayment => !isEditing && draft.type == EntryType.expense;

  PaymentMode get paymentMode => switch (draft.recurrence) {
    RecurrenceKind.installment => PaymentMode.installments,
    RecurrenceKind.subscription || RecurrenceKind.fixedBill => PaymentMode.monthly,
    RecurrenceKind.none => PaymentMode.cash,
  };

  bool get isCredit => draft.paymentMethod == PaymentMethod.credit;

  int get creditTimes => draft.recurrence == RecurrenceKind.installment ? installments : 1;

  int get billingDay => draft.billingDay ?? (draft.date ?? Dates.today()).day;

  int get installments => draft.installments ?? 2;

  Map<EntryField, String> get errors {
    final errors = <EntryField, String>{};
    final amount = draft.amountCents;
    if (amount == null || amount <= 0) errors[EntryField.amount] = 'Falta o valor';
    if (!isReserve && selectedCategory == null) errors[EntryField.category] = 'Falta a categoria';
    final date = draft.date;
    if (date == null) {
      errors[EntryField.date] = 'Falta a data';
    } else if (!draft.recurrence.isRecurring &&
        date.isAfter(Dates.today().add(const Duration(days: 1)))) {
      errors[EntryField.date] = 'Só é possível lançar até amanhã';
    }
    return errors;
  }

  bool get canConfirm =>
      !loading && !saving && (isCancelFixed ? selectedFixed != null : errors.isEmpty);

  String? get missingReason {
    if (isCancelFixed) return selectedFixed == null ? 'Escolha o custo fixo' : null;
    final e = errors;
    return e[EntryField.amount] ?? e[EntryField.category] ?? e[EntryField.date];
  }

  String? get dateWarning {
    final date = draft.date;
    if (date == null || errors.containsKey(EntryField.date)) return null;
    if (!date.isAfter(Dates.today())) return null;
    return draft.recurrence.isRecurring
        ? 'A primeira cobrança será lançada nessa data'
        : 'Data no futuro: confira se está certa';
  }

  (int, int)? get installmentPreview {
    if (draft.recurrence != RecurrenceKind.installment) return null;
    final total = draft.amountCents;
    if (total == null || total <= 0) return null;
    return Money.splitInstallments(total, installments);
  }

  String get descriptionToSave {
    final description = draft.description?.trim();
    if (description != null && description.isNotEmpty) return description;
    final custom = (selectedCategory?.isOther ?? false) ? draft.customCategory?.trim() : null;
    if (custom != null && custom.isNotEmpty) return custom;
    return selectedCategory?.name ?? 'Lançamento';
  }

  RecurrenceKind get _monthlyKind => selectedCategory?.slug == EntryCategory.subscriptions
      ? RecurrenceKind.subscription
      : RecurrenceKind.fixedBill;

  Future<void> init() async {
    if (isReserve) {
      reserveTotalCents = await _reserve.total();
      draft.date ??= Dates.today();
    } else if (isCancelFixed) {
      fixedOptions = await _recurrences.active();
      draft.recurrenceId ??= _matcher.match(draft.fixedName, fixedOptions)?.id;
    } else {
      _allCategories = await _categories.all();
      if (draft.categorySlug == null && draft.categoryId != null) {
        draft.categorySlug = _allCategories
            .where((c) => c.id == draft.categoryId)
            .firstOrNull
            ?.slug;
      }
      final date = draft.date ?? Dates.today();
      draft.date = DateTime(date.year, date.month, date.day);
    }
    loading = false;
    notifyListeners();
  }

  void setReserveMove(ReserveMove move) {
    draft.reserveMove = move;
    notifyListeners();
  }

  void selectFixed(int id) {
    draft.recurrenceId = id;
    notifyListeners();
  }

  void setType(EntryType type) {
    if (draft.type == type) return;
    draft.type = type;
    if (selectedCategory?.kind != type) {
      draft.categorySlug = null;
      draft.customCategory = null;
    }
    if (type == EntryType.income) _clearRecurrence();
    notifyListeners();
  }

  void setAmountText(String text) {
    draft.amountCents = Money.parse(text);
    notifyListeners();
  }

  void setDate(DateTime date) {
    draft.date = DateTime(date.year, date.month, date.day);
    notifyListeners();
  }

  void setDescription(String text) {
    final value = text.trim();
    draft.description = value.isEmpty ? null : value;
    notifyListeners();
  }

  void setPlace(String text) {
    final value = text.trim();
    draft.place = value.isEmpty ? null : value;
    notifyListeners();
  }

  void setPaymentMode(PaymentMode mode) {
    if (mode == paymentMode) return;
    switch (mode) {
      case PaymentMode.cash:
        if (isCredit && draft.recurrence == RecurrenceKind.installment) {
          draft.paymentMethod = _cashMethod;
        }
        _clearRecurrence();
      case PaymentMode.installments:
        if (!isCredit) _cashMethod = draft.paymentMethod;
        _clearRecurrence();
        setCreditTimes(2);
        return;
      case PaymentMode.monthly:
        if (draft.recurrence == RecurrenceKind.installment) _clearRecurrence();
        draft.recurrence = _monthlyKind;
        draft.billingDay ??= (draft.date ?? Dates.today()).day;
    }
    notifyListeners();
  }

  void setCredit(bool credit) {
    if (credit == isCredit) return;
    if (credit) {
      _cashMethod = draft.paymentMethod;
      draft.paymentMethod = PaymentMethod.credit;
    } else {
      draft.paymentMethod = _cashMethod;
      _clearInstallments();
    }
    notifyListeners();
  }

  void setCreditTimes(int times) {
    final count = times.clamp(1, maxCreditTimes);
    draft.paymentMethod = PaymentMethod.credit;
    if (count == 1) {
      _clearInstallments();
    } else {
      draft.recurrence = RecurrenceKind.installment;
      draft.installments = count;
      draft.billingDay ??= (draft.date ?? Dates.today()).day;
    }
    notifyListeners();
  }

  void selectCategory(String slug) {
    if (draft.categorySlug == slug) return;
    draft.categorySlug = slug;
    if (!(selectedCategory?.isOther ?? false)) draft.customCategory = null;
    if (isManual && paymentMode == PaymentMode.monthly) draft.recurrence = _monthlyKind;
    notifyListeners();
  }

  Future<bool> confirm() async {
    if (!canConfirm) return false;
    saving = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _saver.save(_submission());
      return true;
    } catch (_) {
      errorMessage = 'Não foi possível salvar. Tente de novo.';
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  DraftSubmission _submission() => DraftSubmission(
    draft: draft,
    today: Dates.today(),
    description: descriptionToSave,
    billingDay: billingDay,
    installments: installments,
    category: selectedCategory,
    fixedCostId: selectedFixed?.id,
  );

  void _clearRecurrence() {
    draft.recurrence = RecurrenceKind.none;
    draft.installments = null;
    draft.billingDay = null;
  }

  void _clearInstallments() {
    if (draft.recurrence != RecurrenceKind.installment) return;
    _clearRecurrence();
  }
}
