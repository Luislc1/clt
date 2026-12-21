import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../core/utils/money.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/entry_repository.dart';
import '../data/repositories/recurrence_repository.dart';
import '../models/category.dart';
import '../models/entry.dart';
import '../models/entry_draft.dart';
import '../models/enums.dart';
import '../models/recurrence.dart';

enum EntryField {
  amount,
  description,
  place,
  date,
  category,
  customCategory,
  installments,
  billingDay,
}

/// Tela de confirmação / edição (RF-03, RF-04, RF-06, RF-07, RF-09).
class EntryFormController extends ChangeNotifier {
  EntryFormController({
    required this.draft,
    required CategoryRepository categories,
    required EntryRepository entries,
    required RecurrenceRepository recurrences,
  }) : _categoriesRepo = categories,
       _entryRepo = entries,
       _recurrenceRepo = recurrences;

  final EntryDraft draft;
  final CategoryRepository _categoriesRepo;
  final EntryRepository _entryRepo;
  final RecurrenceRepository _recurrenceRepo;

  List<EntryCategory> _allCategories = const [];
  bool loading = true;
  bool saving = false;
  bool saveAsNewCategory = false;
  String? errorMessage;

  bool get isEditing => draft.editingEntryId != null;
  bool get fromVoice => draft.source == EntrySource.voice;

  List<EntryCategory> get categories => _allCategories.where((c) => c.kind == draft.type).toList();

  EntryCategory? get selectedCategory =>
      _allCategories.where((c) => c.slug == draft.categorySlug).firstOrNull;

  bool get showCustomCategory => selectedCategory?.isOther ?? false;

  Future<void> init() async {
    _allCategories = await _categoriesRepo.all();
    if (draft.categorySlug == null && draft.categoryId != null) {
      draft.categorySlug = _allCategories.where((c) => c.id == draft.categoryId).firstOrNull?.slug;
    }
    draft.date ??= Dates.today();
    loading = false;
    notifyListeners();
  }

  // ---------- edição dos campos ----------
  void setType(EntryType type) {
    if (draft.type == type) return;
    draft.type = type;
    if (selectedCategory?.kind != type) draft.categorySlug = null;
    if (type == EntryType.income) draft.recurrence = RecurrenceKind.none;
    notifyListeners();
  }

  void setAmountText(String text) {
    draft.amountCents = Money.parse(text);
    notifyListeners();
  }

  void setDescription(String v) =>
      _set(() => draft.description = v.trim().isEmpty ? null : v.trim());
  void setPlace(String v) => _set(() => draft.place = v.trim().isEmpty ? null : v.trim());
  void setDate(DateTime d) => _set(() => draft.date = DateTime(d.year, d.month, d.day));
  void setCustomCategory(String v) =>
      _set(() => draft.customCategory = v.trim().isEmpty ? null : v.trim());
  void setSaveAsNewCategory(bool v) => _set(() => saveAsNewCategory = v);
  void setChannel(Channel c) => _set(() => draft.channel = c);
  void setPayment(PaymentMethod? p) => _set(() => draft.paymentMethod = p);

  void selectCategory(String slug) => _set(() {
    draft.categorySlug = slug;
    if (!showCustomCategory) {
      draft.customCategory = null;
      saveAsNewCategory = false;
    }
  });

  void setRecurrence(RecurrenceKind kind) => _set(() {
    draft.recurrence = kind;
    if (kind.isRecurring) draft.billingDay ??= (draft.date ?? Dates.today()).day;
    if (kind == RecurrenceKind.installment) draft.installments ??= 2;
    if (kind != RecurrenceKind.installment) draft.installments = null;
  });

  void setInstallments(int n) => _set(() => draft.installments = n.clamp(2, 48));
  void setBillingDay(int d) => _set(() => draft.billingDay = d.clamp(1, 31));

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }

  // ---------- validação ----------
  /// Campo -> mensagem. Vazio = pode confirmar.
  Map<EntryField, String> get errors {
    final e = <EntryField, String>{};
    if (draft.amountCents == null || draft.amountCents! <= 0) {
      e[EntryField.amount] = 'Falta informar o valor';
    }
    if (draft.description == null) e[EntryField.description] = 'Falta informar o produto';
    if (draft.type == EntryType.expense && draft.place == null) {
      e[EntryField.place] = 'Falta informar o lugar';
    }
    final date = draft.date;
    if (date == null) {
      e[EntryField.date] = 'Falta informar a data';
    } else if (!draft.recurrence.isRecurring &&
        date.isAfter(Dates.today().add(const Duration(days: 1)))) {
      e[EntryField.date] = 'Só é possível lançar até amanhã';
    }
    if (selectedCategory == null) e[EntryField.category] = 'Escolha uma categoria';
    if (showCustomCategory && draft.customCategory == null) {
      e[EntryField.customCategory] = 'Diga qual é a categoria';
    }
    if (draft.recurrence == RecurrenceKind.installment &&
        (draft.installments == null || draft.installments! < 2)) {
      e[EntryField.installments] = 'Informe as parcelas';
    }
    if (draft.recurrence.isRecurring && draft.billingDay == null) {
      e[EntryField.billingDay] = 'Informe o dia da cobrança';
    }
    return e;
  }

  bool get canConfirm => !loading && !saving && errors.isEmpty;

  /// Aviso (não bloqueia) para data futura aceita: amanhã, ou 1ª cobrança futura (RN-03).
  String? get dateWarning {
    final date = draft.date;
    if (date == null || errors.containsKey(EntryField.date)) return null;
    if (!date.isAfter(Dates.today())) return null;
    return draft.recurrence.isRecurring
        ? 'A primeira cobrança será lançada nessa data'
        : 'Data no futuro: confira se está certa';
  }

  /// (valor da parcela, valor da 1ª parcela) para mostrar "3x de R$ 150,00".
  (int, int)? get installmentPreview {
    if (draft.recurrence != RecurrenceKind.installment) return null;
    final total = draft.amountCents;
    final n = draft.installments;
    if (total == null || n == null || n < 2) return null;
    return Money.splitInstallments(total, n);
  }

  // ---------- salvar ----------
  Future<bool> confirm() async {
    if (!canConfirm) return false;
    saving = true;
    errorMessage = null;
    notifyListeners();
    try {
      var category = selectedCategory!;
      var custom = showCustomCategory ? draft.customCategory : null;
      if (showCustomCategory && saveAsNewCategory && custom != null) {
        category = await _categoriesRepo.createCustom(custom, draft.type);
        custom = null;
      }

      if (isEditing) {
        final current = await _entryRepo.byId(draft.editingEntryId!);
        await _entryRepo.update(_buildEntry(category.id!, custom, existing: current));
      } else if (!draft.recurrence.isRecurring) {
        await _entryRepo.insert(_buildEntry(category.id!, custom));
      } else {
        await _saveRecurrence(category.id!, custom);
      }
      return true;
    } catch (_) {
      errorMessage = 'Não foi possível salvar. Tente de novo.';
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  Entry _buildEntry(int categoryId, String? custom, {Entry? existing}) => Entry(
    id: draft.editingEntryId,
    type: draft.type,
    amountCents: draft.amountCents!,
    description: draft.description!,
    place: draft.place,
    date: draft.date!,
    categoryId: categoryId,
    customCategory: custom,
    channel: draft.channel,
    paymentMethod: draft.paymentMethod,
    recurrenceId: existing?.recurrenceId,
    installmentNumber: existing?.installmentNumber,
    refMonth: existing?.refMonth,
    source: existing?.source ?? draft.source,
    transcript: draft.transcript,
    createdAt: existing?.createdAt,
  );

  Future<void> _saveRecurrence(int categoryId, String? custom) async {
    final isInstallment = draft.recurrence == RecurrenceKind.installment;
    var amount = draft.amountCents!;
    int? first;
    if (isInstallment) {
      final (each, firstAmount) = Money.splitInstallments(amount, draft.installments!);
      amount = each;
      first = firstAmount == each ? null : firstAmount;
    }
    final start = draft.date!;
    final recurrence = Recurrence(
      kind: draft.recurrence,
      description: draft.description!,
      place: draft.place,
      amountCents: amount,
      firstAmountCents: first,
      categoryId: categoryId,
      customCategory: custom,
      channel: draft.channel,
      paymentMethod: draft.paymentMethod,
      billingDay: draft.billingDay ?? start.day,
      startDate: start,
      totalInstallments: isInstallment ? draft.installments : null,
    );
    await _recurrenceRepo.insert(recurrence);
    // Lança já o mês atual (e meses passados, se a data inicial for antiga).
    await _recurrenceRepo.materializeDue(Dates.today());
  }
}
