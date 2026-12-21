import 'entry.dart';
import 'enums.dart';

/// Rascunho de lançamento: vem da IA (voz), do lançamento manual ou de uma edição.
/// Nada vira `Entry` sem passar pela confirmação (RN-09).
class EntryDraft {
  EntryDraft({
    this.type = EntryType.expense,
    this.amountCents,
    this.description,
    this.place,
    this.date,
    this.categorySlug,
    this.customCategory,
    this.channel = Channel.inPerson,
    this.paymentMethod,
    this.recurrence = RecurrenceKind.none,
    this.installments,
    this.billingDay,
    this.transcript,
    this.source = EntrySource.manual,
    this.confidence,
    this.editingEntryId,
    this.categoryId,
  });

  EntryType type;

  /// Em parcelado é o valor TOTAL da compra; a divisão acontece ao salvar.
  int? amountCents;
  String? description;
  String? place;
  DateTime? date;
  String? categorySlug;
  String? customCategory;
  Channel channel;
  PaymentMethod? paymentMethod;
  RecurrenceKind recurrence;
  int? installments;
  int? billingDay;
  String? transcript;
  EntrySource source;
  double? confidence;

  /// Preenchido quando o formulário edita um lançamento existente.
  int? editingEntryId;

  /// Na edição, a categoria chega pelo id; o controller resolve o slug.
  int? categoryId;

  factory EntryDraft.manual(DateTime today) => EntryDraft(date: today, source: EntrySource.manual);

  /// Rascunho para editar um lançamento já salvo (RF-09). Recorrência não é editada aqui.
  factory EntryDraft.fromEntry(Entry e) => EntryDraft(
    type: e.type,
    amountCents: e.amountCents,
    description: e.description,
    place: e.place,
    date: e.date,
    categoryId: e.categoryId,
    customCategory: e.customCategory,
    channel: e.channel,
    paymentMethod: e.paymentMethod,
    transcript: e.transcript,
    source: e.source,
    editingEntryId: e.id,
  );
}
