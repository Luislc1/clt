import 'package:sqflite/sqflite.dart';

class Migration {
  const Migration(this.version, this.statements);

  final int version;
  final List<String> statements;

  void apply(Batch batch) {
    for (final statement in statements) {
      batch.execute(statement);
    }
  }
}
