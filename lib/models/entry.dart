import '../core/utils/dates.dart';
import 'enums.dart';

/// Um lançamento (despesa ou receita).
class Entry {
  const Entry({
    this.id,
    required this.type,
    required this.amountCents,
    required this.description,
    this.place,
    required this.date,
    required this.categoryId,
    this.customCategory,
    required this.channel,
    this.paymentMethod,
    this.recurrenceId,
    this.installmentNumber,
    this.refMonth,
    required this.source,
    this.transcript,
    this.createdAt,
    this.categoryName,
    this.categoryIcon,
    this.categorySlug,
    this.totalInstallments,
  });

  final int? id;
  final EntryType type;
  final int amountCents;
  final String description;
  final String? place;
  final DateTime date;
  final int categoryId;
  final String? customCategory;
  final Channel channel;
  final PaymentMethod? paymentMethod;
  final int? recurrenceId;
  final int? installmentNumber;
  final String? refMonth;
  final EntrySource source;
  final String? transcript;
  final DateTime? createdAt;

  // Campos de leitura vindos de JOIN (não são salvos em `entries`).
  final String? categoryName;
  final String? categoryIcon;
  final String? categorySlug;
  final int? totalInstallments;

  /// Nome da categoria para exibir: o texto de "Outro" tem prioridade.
  String get categoryLabel => (customCategory != null && customCategory!.trim().isNotEmpty)
      ? customCategory!
      : (categoryName ?? '');

  /// "Fone (2/3)" para parcelas.
  String get displayTitle {
    if (installmentNumber != null && totalInstallments != null) {
      return '$description ($installmentNumber/$totalInstallments)';
    }
    return description;
  }

  /// Valor com sinal: despesa negativa.
  int get signedCents => type == EntryType.expense ? -amountCents : amountCents;

  factory Entry.fromMap(Map<String, Object?> m) => Entry(
    id: m['id'] as int?,
    type: EntryType.fromDb(m['type'] as String),
    amountCents: m['amount_cents'] as int,
    description: m['description'] as String,
    place: m['place'] as String?,
    date: Dates.fromIso(m['date'] as String),
    categoryId: m['category_id'] as int,
    customCategory: m['custom_category'] as String?,
    channel: Channel.fromDb(m['channel'] as String),
    paymentMethod: PaymentMethod.fromDb(m['payment_method'] as String?),
    recurrenceId: m['recurrence_id'] as int?,
    installmentNumber: m['installment_number'] as int?,
    refMonth: m['ref_month'] as String?,
    source: EntrySource.fromDb(m['source'] as String),
    transcript: m['transcript'] as String?,
    createdAt: DateTime.tryParse((m['created_at'] as String?) ?? ''),
    categoryName: m['category_name'] as String?,
    categoryIcon: m['category_icon'] as String?,
    categorySlug: m['category_slug'] as String?,
    totalInstallments: m['total_installments'] as int?,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'type': type.db,
    'amount_cents': amountCents,
    'description': description,
    'place': place,
    'date': Dates.toIso(date),
    'category_id': categoryId,
    'custom_category': customCategory,
    'channel': channel.db,
    'payment_method': paymentMethod?.db,
    'recurrence_id': recurrenceId,
    'installment_number': installmentNumber,
    'ref_month': refMonth,
    'source': source.db,
    'transcript': transcript,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
  };
}
