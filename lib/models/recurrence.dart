import '../core/utils/dates.dart';
import 'enums.dart';

/// Assinatura, conta fixa ou compra parcelada: vira custo mensal (RF-06).
class Recurrence {
  const Recurrence({
    this.id,
    required this.kind,
    required this.description,
    this.place,
    required this.amountCents,
    this.firstAmountCents,
    required this.categoryId,
    this.customCategory,
    required this.channel,
    this.paymentMethod,
    required this.billingDay,
    required this.startDate,
    this.totalInstallments,
    this.endDate,
    this.lastRefMonth,
    this.active = true,
    this.createdAt,
    this.categoryName,
    this.categoryIcon,
    this.categorySlug,
  }) : assert(kind != RecurrenceKind.none);

  final int? id;
  final RecurrenceKind kind;
  final String description;
  final String? place;

  /// Valor por mês (assinatura/conta) ou por parcela (parcelado).
  final int amountCents;

  /// Só parcelado: 1ª parcela com a diferença de arredondamento.
  final int? firstAmountCents;
  final int categoryId;
  final String? customCategory;
  final Channel channel;
  final PaymentMethod? paymentMethod;
  final int billingDay;
  final DateTime startDate;
  final int? totalInstallments;

  /// Fim da cobrança (preenchido ao cancelar): último dia do mês do cancelamento.
  final DateTime? endDate;

  /// Último mês (AAAA-MM) já lançado pelo motor. Meses até ele nunca são lançados de novo,
  /// mesmo que o usuário exclua o lançamento gerado (RF-09).
  final String? lastRefMonth;
  final bool active;
  final DateTime? createdAt;

  final String? categoryName;
  final String? categoryIcon;
  final String? categorySlug;

  bool get isCancelled => endDate != null;

  int get totalCents {
    if (kind != RecurrenceKind.installment || totalInstallments == null) {
      return amountCents;
    }
    return (firstAmountCents ?? amountCents) + amountCents * (totalInstallments! - 1);
  }

  Recurrence copyWith({
    int? id,
    int? amountCents,
    int? billingDay,
    DateTime? endDate,
    bool? active,
  }) => Recurrence(
    id: id ?? this.id,
    kind: kind,
    description: description,
    place: place,
    amountCents: amountCents ?? this.amountCents,
    firstAmountCents: firstAmountCents,
    categoryId: categoryId,
    customCategory: customCategory,
    channel: channel,
    paymentMethod: paymentMethod,
    billingDay: billingDay ?? this.billingDay,
    startDate: startDate,
    totalInstallments: totalInstallments,
    endDate: endDate ?? this.endDate,
    lastRefMonth: lastRefMonth,
    active: active ?? this.active,
    createdAt: createdAt,
    categoryName: categoryName,
    categoryIcon: categoryIcon,
    categorySlug: categorySlug,
  );

  factory Recurrence.fromMap(Map<String, Object?> m) => Recurrence(
    id: m['id'] as int?,
    kind: RecurrenceKind.fromDb(m['kind'] as String),
    description: m['description'] as String,
    place: m['place'] as String?,
    amountCents: m['amount_cents'] as int,
    firstAmountCents: m['first_amount_cents'] as int?,
    categoryId: m['category_id'] as int,
    customCategory: m['custom_category'] as String?,
    channel: Channel.fromDb(m['channel'] as String),
    paymentMethod: PaymentMethod.fromDb(m['payment_method'] as String?),
    billingDay: m['billing_day'] as int,
    startDate: Dates.fromIso(m['start_date'] as String),
    totalInstallments: m['total_installments'] as int?,
    endDate: Dates.tryParseIso(m['end_date'] as String?),
    lastRefMonth: m['last_ref_month'] as String?,
    active: (m['active'] as int) == 1,
    createdAt: DateTime.tryParse((m['created_at'] as String?) ?? ''),
    categoryName: m['category_name'] as String?,
    categoryIcon: m['category_icon'] as String?,
    categorySlug: m['category_slug'] as String?,
  );

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'kind': kind.db,
    'description': description,
    'place': place,
    'amount_cents': amountCents,
    'first_amount_cents': firstAmountCents,
    'category_id': categoryId,
    'custom_category': customCategory,
    'channel': channel.db,
    'payment_method': paymentMethod?.db,
    'billing_day': billingDay,
    'start_date': Dates.toIso(startDate),
    'total_installments': totalInstallments,
    'end_date': endDate == null ? null : Dates.toIso(endDate!),
    'last_ref_month': lastRefMonth,
    'active': active ? 1 : 0,
    'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
  };
}
