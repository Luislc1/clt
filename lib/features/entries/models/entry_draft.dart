import 'package:clt/features/entries/models/entry.dart';
import 'package:clt/features/entries/models/entry_type.dart';
import 'package:clt/features/entries/models/channel.dart';
import 'package:clt/features/recurrences/models/recurrence_kind.dart';
import 'package:clt/features/entries/models/entry_source.dart';
import 'package:clt/features/entries/models/draft_action.dart';
import 'package:clt/features/investments/models/reserve_move.dart';
import 'package:clt/features/entries/models/payment_method.dart';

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
    this.action = DraftAction.entry,
    this.fixedName,
    this.recurrenceId,
    this.reserveMove,
  });

  ReserveMove? reserveMove;

  DraftAction action;

  String? fixedName;

  int? recurrenceId;

  EntryType type;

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

  int? editingEntryId;

  int? categoryId;

  factory EntryDraft.manual(DateTime today) => EntryDraft(date: today, source: EntrySource.manual);

  factory EntryDraft.reserve(ReserveMove move, DateTime today) => EntryDraft(
    action: DraftAction.reserve,
    reserveMove: move,
    date: today,
    source: EntrySource.manual,
  );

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
