import 'package:sqflite/sqflite.dart';

abstract interface class DatabaseSeeder {
  void seed(Batch batch, {bool onlyMissing = false});
}
