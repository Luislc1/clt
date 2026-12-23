import 'package:clt/features/categories/models/entry_category.dart';
import 'package:clt/features/entries/models/channel.dart';
import 'package:clt/features/entries/models/entry.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/models/payment_method.dart';
import 'package:clt/features/recurrences/models/recurrence.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';

abstract final class TestData {
  static const transport = EntryCategory(
    id: 1,
    slug: 'transporte',
    name: 'Transporte',
    kind: EntryType.expense,
    icon: 'directions_car',
  );
  static const market = EntryCategory(
    id: 2,
    slug: 'mercado',
    name: 'Mercado',
    kind: EntryType.expense,
    icon: 'shopping_cart',
  );
  static const subscriptions = EntryCategory(
    id: 3,
    slug: 'assinaturas',
    name: 'Assinaturas',
    kind: EntryType.expense,
    icon: 'subscriptions',
  );
  static const other = EntryCategory(
    id: 4,
    slug: 'outro',
    name: 'Outro',
    kind: EntryType.expense,
    icon: 'more_horiz',
  );
  static const salary = EntryCategory(
    id: 5,
    slug: 'salario',
    name: 'Salário',
    kind: EntryType.income,
    icon: 'payments',
  );
  static const otherIncome = EntryCategory(
    id: 6,
    slug: 'outra_receita',
    name: 'Outra receita',
    kind: EntryType.income,
    icon: 'more_horiz',
  );

  static const categories = [transport, market, subscriptions, other, salary, otherIncome];

  static Entry entry({
    int? id,
    EntryType type = EntryType.expense,
    int amountCents = 1000,
    String description = 'Lançamento',
    DateTime? date,
    EntryCategory category = market,
    EntrySource source = EntrySource.manual,
    int? recurrenceId,
  }) => Entry(
    id: id,
    type: type,
    amountCents: amountCents,
    description: description,
    date: date ?? DateTime.now(),
    categoryId: category.id!,
    categoryName: category.name,
    categoryIcon: category.icon,
    categorySlug: category.slug,
    channel: Channel.inPerson,
    paymentMethod: PaymentMethod.pix,
    source: source,
    recurrenceId: recurrenceId,
  );

  static Recurrence recurrence({
    int? id = 1,
    RecurrenceKind kind = RecurrenceKind.subscription,
    String description = 'Netflix',
    int amountCents = 5590,
    int? firstAmountCents,
    int billingDay = 10,
    DateTime? startDate,
    int? totalInstallments,
    DateTime? endDate,
    String? lastRefMonth,
    EntryCategory category = subscriptions,
  }) => Recurrence(
    id: id,
    kind: kind,
    description: description,
    amountCents: amountCents,
    firstAmountCents: firstAmountCents,
    categoryId: category.id!,
    categoryName: category.name,
    categoryIcon: category.icon,
    categorySlug: category.slug,
    channel: Channel.online,
    paymentMethod: PaymentMethod.credit,
    billingDay: billingDay,
    startDate: startDate ?? DateTime(2026, 1, billingDay),
    totalInstallments: totalInstallments,
    endDate: endDate,
    lastRefMonth: lastRefMonth,
  );
}
