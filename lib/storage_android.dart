import 'package:sqflite/sqflite.dart';

late Database db;
Future<String?> read() async {
  db = await openDatabase(
    'studio.db',
    version: 1,
    onCreate: (d, v) => d.execute(
      'CREATE TABLE studio(id INTEGER PRIMARY KEY, value TEXT NOT NULL)',
    ),
  );
  final rows = await db.query('studio');
  return rows.isEmpty ? null : rows.first['value'] as String;
}

Future<void> write(String raw) async {
  await db.insert('studio', {
    'id': 1,
    'value': raw,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}
