import 'dart:convert';

import '../../core/utils/dates.dart';
import '../../core/utils/money.dart';
import '../../models/category.dart';
import '../../models/entry_draft.dart';
import '../../models/enums.dart';
import '../../models/reserve_movement.dart';

/// Valida o JSON devolvido pela IA e monta o rascunho (RN-10). Igual para todo provedor.
class ExpenseParser {
  ExpenseParser._();

  /// Extrai o primeiro objeto JSON de um texto (aceita cercas de markdown em volta).
  static Map<String, Object?>? extractJsonObject(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    try {
      final value = jsonDecode(text.substring(start, end + 1));
      return value is Map<String, Object?> ? value : null;
    } catch (_) {
      return null;
    }
  }

  static EntryDraft toDraft(
    Map<String, Object?> j, {
    required String transcript,
    required DateTime today,
    required List<EntryCategory> categories,
  }) {
    String? clean(Object? v) {
      final s = (v is String ? v : null)?.trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final action = DraftAction.fromAi(j['acao'] as String?);
    if (action == DraftAction.reserve) {
      final raw = j['valor_total'];
      final cents = Money.fromReais(raw is num ? raw : null);
      return EntryDraft(
        action: DraftAction.reserve,
        reserveMove: ReserveMove.fromAi(j['reserva_movimento'] as String?),
        amountCents: (cents != null && cents > 0) ? cents : null,
        date: Dates.tryParseIso(j['data'] as String?) ?? today,
        transcript: transcript,
        source: EntrySource.voice,
      );
    }
    if (action == DraftAction.cancelFixed) {
      return EntryDraft(
        action: DraftAction.cancelFixed,
        fixedName: clean(j['fixo_nome']) ?? clean(j['lugar']) ?? clean(j['produto']),
        transcript: transcript,
        source: EntrySource.voice,
      );
    }

    final type = EntryType.fromAi(j['tipo'] as String?);
    final slugs = categories.map((c) => c.slug).toSet();
    var slug = j['categoria'] as String?;
    if (slug == null || !slugs.contains(slug)) {
      slug = type == EntryType.income ? EntryCategory.otherIncome : EntryCategory.otherExpense;
    }
    // Receita nunca é recorrente nem no crédito (assinaturas, contas e parcelas são despesas).
    var recurrence = type == EntryType.income
        ? RecurrenceKind.none
        : RecurrenceKind.fromAi(j['recorrencia'] as String?);
    var payment = type == EntryType.income ? null : PaymentMethod.fromAi(j['pagamento'] as String?);
    final installments = (j['parcelas'] as num?)?.toInt();
    final billingDay = (j['dia_cobranca'] as num?)?.toInt();

    // Padrão é à vista. Parcelado é sempre no crédito; crédito em 2x ou mais vira parcelado.
    if (recurrence == RecurrenceKind.installment) payment = PaymentMethod.credit;
    if (payment == PaymentMethod.credit &&
        recurrence == RecurrenceKind.none &&
        (installments ?? 1) >= 2) {
      recurrence = RecurrenceKind.installment;
    }
    final date = Dates.tryParseIso(j['data'] as String?) ?? today;

    final isOther = slug == EntryCategory.otherExpense || slug == EntryCategory.otherIncome;

    return EntryDraft(
      type: type,
      amountCents: Money.fromReais(j['valor_total'] as num?),
      description: clean(j['produto']),
      place: clean(j['lugar']),
      date: date,
      categorySlug: slug,
      customCategory: isOther ? clean(j['categoria_outro']) : null,
      channel: Channel.fromAi(j['canal'] as String?),
      paymentMethod: payment,
      recurrence: recurrence,
      installments: recurrence == RecurrenceKind.installment
          ? (installments ?? 2).clamp(2, 48)
          : null,
      billingDay: recurrence.isRecurring
          ? (billingDay != null && billingDay >= 1 && billingDay <= 31 ? billingDay : date.day)
          : null,
      transcript: transcript,
      source: EntrySource.voice,
      confidence: (j['confianca'] as num?)?.toDouble(),
    );
  }
}
