import 'package:flutter/foundation.dart';

import '../core/utils/dates.dart';
import '../core/utils/money.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/entry_repository.dart';
import '../data/repositories/recurrence_repository.dart';
import '../data/repositories/reserve_repository.dart';
import '../data/repositories/salary_repository.dart';
import '../models/category.dart';
import '../models/entry.dart';
import '../models/entry_draft.dart';
import '../models/enums.dart';
import '../models/recurrence.dart';
import '../models/reserve_movement.dart';

/// Campos obrigatórios: valor, categoria e data (RN-05). Produto e lugar são opcionais.
enum EntryField { amount, category, date }

/// Como pagou: à vista (padrão), parcelado no crédito ou todo mês (assinatura/conta fixa).
enum PaymentMode { cash, installments, monthly }

/// "Entendi assim" (voz), "Lançar digitando" (manual) e edição (RF-03, RF-07, RF-09).
/// Canal e forma de pagamento à vista vêm da IA e são salvos como vieram.
class EntryFormController extends ChangeNotifier {
  EntryFormController({
    required this.draft,
    required CategoryRepository categories,
    required EntryRepository entries,
    required RecurrenceRepository recurrences,
    required SalaryRepository salaries,
    required ReserveRepository reserve,
  }) : _categoriesRepo = categories,
       _entryRepo = entries,
       _recurrenceRepo = recurrences,
       _salaryRepo = salaries,
       _reserveRepo = reserve;

  final EntryDraft draft;
  final CategoryRepository _categoriesRepo;
  final EntryRepository _entryRepo;
  final RecurrenceRepository _recurrenceRepo;
  final SalaryRepository _salaryRepo;
  final ReserveRepository _reserveRepo;

  List<EntryCategory> _allCategories = const [];
  bool loading = true;
  bool saving = false;
  String? errorMessage;

  bool get isEditing => draft.editingEntryId != null;
  bool get fromVoice => draft.source == EntrySource.voice && !isEditing;
  bool get isManual => !fromVoice && !isEditing;

  /// Receita na categoria Salário vira o salário do mês da data (substitui o anterior).
  bool get isSalary =>
      !isEditing && draft.type == EntryType.income && selectedCategory?.slug == salarySlug;

  static const salarySlug = 'salario';

  List<EntryCategory> get categories => _allCategories.where((c) => c.kind == draft.type).toList();

  EntryCategory? get selectedCategory =>
      _allCategories.where((c) => c.slug == draft.categorySlug).firstOrNull;

  /// Nome que aparece no card: em "Outro", junto com o nome sugerido pela IA, se houver.
  String? get categoryLabel {
    final c = selectedCategory;
    if (c == null) return null;
    final custom = c.isOther ? draft.customCategory : null;
    return custom == null ? c.name : '${c.name} · $custom';
  }

  // ---------- reserva de emergência ----------
  bool get isReserve => draft.action == DraftAction.reserve;

  ReserveMove get reserveMove => draft.reserveMove ?? ReserveMove.deposit;

  void setReserveMove(ReserveMove m) {
    draft.reserveMove = m;
    notifyListeners();
  }

  /// Total atual da reserva, para mostrar ao corrigir.
  int reserveTotalCents = 0;

  // ---------- cancelar custo fixo (por voz) ----------
  bool get isCancelFixed => draft.action == DraftAction.cancelFixed;

  /// Custos fixos ativos para escolher qual cancelar.
  List<Recurrence> fixedOptions = const [];

  Recurrence? get selectedFixed =>
      fixedOptions.where((r) => r.id == draft.recurrenceId).firstOrNull;

  void selectFixed(int id) {
    draft.recurrenceId = id;
    notifyListeners();
  }

  /// Acha o custo fixo pelo nome falado: igual primeiro, depois um contendo o outro.
  static Recurrence? matchFixed(String? name, List<Recurrence> options) {
    final wanted = _normalize(name ?? '');
    if (wanted.isEmpty) return null;
    String keyOf(Recurrence r) => _normalize('${r.description} ${r.place ?? ''}');
    return options.where((r) => _normalize(r.description) == wanted).firstOrNull ??
        options.where((r) => keyOf(r).contains(wanted)).firstOrNull ??
        options.where((r) => wanted.contains(_normalize(r.description))).firstOrNull;
  }

  static String _normalize(String s) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const to = 'aaaaaeeeeiiiiooooouuuuc';
    final lower = s.toLowerCase();
    final buf = StringBuffer();
    for (final ch in lower.split('')) {
      final i = from.indexOf(ch);
      buf.write(i >= 0 ? to[i] : ch);
    }
    // Tira o que vem entre parênteses ("Netflix (assinatura)") e pontuação.
    return buf
        .toString()
        .replaceAll(RegExp(r'\(.*?\)'), ' ')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  Future<void> init() async {
    if (isReserve) {
      reserveTotalCents = await _reserveRepo.total();
      draft.date ??= Dates.today();
      loading = false;
      notifyListeners();
      return;
    }
    if (isCancelFixed) {
      fixedOptions = await _recurrenceRepo.active();
      draft.recurrenceId ??= matchFixed(draft.fixedName, fixedOptions)?.id;
      loading = false;
      notifyListeners();
      return;
    }
    _allCategories = await _categoriesRepo.all();
    if (draft.categorySlug == null && draft.categoryId != null) {
      draft.categorySlug = _allCategories.where((c) => c.id == draft.categoryId).firstOrNull?.slug;
    }
    final d = draft.date ?? Dates.today();
    draft.date = DateTime(d.year, d.month, d.day);
    loading = false;
    notifyListeners();
  }

  // ---------- edição ----------
  /// Só aparece no lançamento manual: na voz, quem decide é a IA.
  void setType(EntryType type) {
    if (draft.type == type) return;
    draft.type = type;
    if (selectedCategory?.kind != type) {
      draft.categorySlug = null;
      draft.customCategory = null;
    }
    if (type == EntryType.income) {
      draft.recurrence = RecurrenceKind.none;
      draft.installments = null;
      draft.billingDay = null;
    }
    notifyListeners();
  }

  void setAmountText(String text) {
    draft.amountCents = Money.parse(text);
    notifyListeners();
  }

  void setDate(DateTime d) {
    draft.date = DateTime(d.year, d.month, d.day);
    notifyListeners();
  }

  /// "O que foi" (produto). Opcional: sem ele, a descrição é o nome da categoria.
  void setDescription(String text) {
    final v = text.trim();
    draft.description = v.isEmpty ? null : v;
    notifyListeners();
  }

  /// "Onde" (loja, site ou app). Opcional.
  void setPlace(String text) {
    final v = text.trim();
    draft.place = v.isEmpty ? null : v;
    notifyListeners();
  }

  // ---------- pagamento (à vista ou crédito em N vezes) ----------
  // Forma à vista que a IA entendeu (Pix, débito...), para voltar a ela ao sair do crédito.
  PaymentMethod? _cashMethod;

  /// "Como pagou" aparece em despesas novas (na edição, a recorrência já existe).
  bool get showPayment => !isEditing && draft.type == EntryType.expense;

  PaymentMode get paymentMode => switch (draft.recurrence) {
    RecurrenceKind.installment => PaymentMode.installments,
    RecurrenceKind.subscription || RecurrenceKind.fixedBill => PaymentMode.monthly,
    RecurrenceKind.none => PaymentMode.cash,
  };

  /// À vista, Parcelado (começa em 2x no crédito) ou Todo mês (no dia da data).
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

  /// Assinatura se a categoria é Assinaturas; senão conta fixa (aluguel, internet…).
  RecurrenceKind get _monthlyKind => selectedCategory?.slug == 'assinaturas'
      ? RecurrenceKind.subscription
      : RecurrenceKind.fixedBill;

  void _clearRecurrence() {
    draft.recurrence = RecurrenceKind.none;
    draft.installments = null;
    draft.billingDay = null;
  }

  bool get isCredit => draft.paymentMethod == PaymentMethod.credit;

  /// Vezes no crédito (1 = crédito à vista).
  int get creditTimes => draft.recurrence == RecurrenceKind.installment ? installments : 1;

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

  /// 1 a 48 vezes. Duas ou mais viram parcelado (uma parcela por mês, RF-06).
  void setCreditTimes(int times) {
    final n = times.clamp(1, 48);
    draft.paymentMethod = PaymentMethod.credit;
    if (n == 1) {
      _clearInstallments();
    } else {
      draft.recurrence = RecurrenceKind.installment;
      draft.installments = n;
      draft.billingDay ??= (draft.date ?? Dates.today()).day;
    }
    notifyListeners();
  }

  void _clearInstallments() {
    if (draft.recurrence != RecurrenceKind.installment) return;
    draft.recurrence = RecurrenceKind.none;
    draft.installments = null;
    draft.billingDay = null;
  }

  void selectCategory(String slug) {
    if (draft.categorySlug == slug) return;
    draft.categorySlug = slug;
    // O nome sugerido pela IA só vale para a categoria "Outro".
    if (!(selectedCategory?.isOther ?? false)) draft.customCategory = null;
    // "Todo mês" escolhido à mão acompanha a categoria (Assinaturas ou conta fixa).
    if (isManual && paymentMode == PaymentMode.monthly) draft.recurrence = _monthlyKind;
    notifyListeners();
  }

  // ---------- validação ----------
  /// Campo -> mensagem. Vazio = pode confirmar.
  Map<EntryField, String> get errors {
    final e = <EntryField, String>{};
    if (draft.amountCents == null || draft.amountCents! <= 0) {
      e[EntryField.amount] = 'Falta o valor';
    }
    if (!isReserve && selectedCategory == null) {
      e[EntryField.category] = 'Falta a categoria';
    }
    final date = draft.date;
    if (date == null) {
      e[EntryField.date] = 'Falta a data';
    } else if (!draft.recurrence.isRecurring &&
        date.isAfter(Dates.today().add(const Duration(days: 1)))) {
      e[EntryField.date] = 'Só é possível lançar até amanhã';
    }
    return e;
  }

  bool get canConfirm =>
      !loading && !saving && (isCancelFixed ? selectedFixed != null : errors.isEmpty);

  /// O que impede de confirmar, para o botão desativado dizer ("Falta o valor").
  String? get missingReason {
    if (isCancelFixed) return selectedFixed == null ? 'Escolha o custo fixo' : null;
    final e = errors;
    return e[EntryField.amount] ?? e[EntryField.category] ?? e[EntryField.date];
  }

  /// Aviso (não bloqueia) para data futura aceita: amanhã, ou 1ª cobrança futura (RN-03).
  String? get dateWarning {
    final date = draft.date;
    if (date == null || errors.containsKey(EntryField.date)) return null;
    if (!date.isAfter(Dates.today())) return null;
    return draft.recurrence.isRecurring
        ? 'A primeira cobrança será lançada nessa data'
        : 'Data no futuro: confira se está certa';
  }

  /// Dia do mês em que a recorrência é lançada.
  int get billingDay => draft.billingDay ?? (draft.date ?? Dates.today()).day;

  int get installments => draft.installments ?? 2;

  /// (valor da parcela, valor da 1ª parcela) para mostrar "3x de R$ 150,00".
  (int, int)? get installmentPreview {
    if (draft.recurrence != RecurrenceKind.installment) return null;
    final total = draft.amountCents;
    if (total == null || total <= 0) return null;
    return Money.splitInstallments(total, installments);
  }

  /// Descrição salva: a que a IA entendeu ou, sem ela, o nome da categoria.
  String get descriptionToSave {
    final d = draft.description?.trim();
    if (d != null && d.isNotEmpty) return d;
    final custom = (selectedCategory?.isOther ?? false) ? draft.customCategory?.trim() : null;
    if (custom != null && custom.isNotEmpty) return custom;
    return selectedCategory?.name ?? 'Lançamento';
  }

  // ---------- salvar ----------
  Future<bool> confirm() async {
    if (!canConfirm) return false;
    saving = true;
    errorMessage = null;
    notifyListeners();
    try {
      if (isCancelFixed) {
        await _recurrenceRepo.cancel(selectedFixed!.id!, Dates.today());
        return true;
      }
      if (isReserve) {
        final cents = draft.amountCents!;
        final date = draft.date!;
        await switch (reserveMove) {
          ReserveMove.deposit => _reserveRepo.deposit(cents, date, byVoice: fromVoice),
          ReserveMove.withdraw => _reserveRepo.withdraw(cents, date, byVoice: fromVoice),
          ReserveMove.adjust => _reserveRepo.setTotal(cents, date, byVoice: fromVoice),
        };
        return true;
      }
      final category = selectedCategory!;
      final custom = category.isOther ? draft.customCategory : null;
      if (isSalary) {
        await _salaryRepo.set(draft.date!, draft.amountCents!);
      } else if (isEditing) {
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
    description: descriptionToSave,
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
      final (each, firstAmount) = Money.splitInstallments(amount, installments);
      amount = each;
      first = firstAmount == each ? null : firstAmount;
    }
    final recurrence = Recurrence(
      kind: draft.recurrence,
      description: descriptionToSave,
      place: draft.place,
      amountCents: amount,
      firstAmountCents: first,
      categoryId: categoryId,
      customCategory: custom,
      channel: draft.channel,
      paymentMethod: draft.paymentMethod,
      billingDay: billingDay,
      startDate: draft.date!,
      totalInstallments: isInstallment ? installments : null,
    );
    await _recurrenceRepo.insert(recurrence);
    // Lança já o mês atual (e meses passados, se a data inicial for antiga).
    await _recurrenceRepo.materializeDue(Dates.today());
  }
}
