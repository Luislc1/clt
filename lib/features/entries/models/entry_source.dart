enum EntrySource {
  voice('voice'),
  manual('manual'),
  recurrence('recurrence');

  const EntrySource(this.db);
  final String db;

  static EntrySource fromDb(String v) => values.firstWhere((e) => e.db == v);
}
