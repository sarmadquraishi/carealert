import 'package:carealert/db/database_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<DatabaseHelper> openTestDatabase() async {
  sqfliteFfiInit();
  final helper = DatabaseHelper(
    dbPath: inMemoryDatabasePath,
    factory: databaseFactoryFfi,
  );
  await helper.database;
  return helper;
}
