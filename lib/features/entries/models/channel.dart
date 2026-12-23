enum Channel {
  inPerson('in_person', 'presencial', 'Presencial'),
  online('online', 'online', 'Online');

  const Channel(this.db, this.ai, this.label);
  final String db;
  final String ai;
  final String label;

  static Channel fromDb(String v) => values.firstWhere((e) => e.db == v);
  static Channel fromAi(String? v) => values.firstWhere((e) => e.ai == v, orElse: () => inPerson);
}
