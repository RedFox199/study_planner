import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// LOGIC: This holds the open database so we only open the file once.
Database? _db;

// LOGIC: This opens goals.db and creates the table on the first run.
Future<void> initDatabase() async {
  _db = await openDatabase(
    join(await getDatabasesPath(), 'goals.db'),
    version: 1,
    onCreate: (Database db, int version) {
      return db.execute(
        'CREATE TABLE goals('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'subject TEXT, '
        'hours INTEGER, '
        'done INTEGER'
        ')',
      );
    },
  );
}

// LOGIC: This gives back the open database, opening it if needed.
Future<Database> _getDatabase() async {
  if (_db != null) {
    return _db!;
  }
  await initDatabase();
  return _db!;
}

// LOGIC: This saves one goal and returns its new id.
Future<int> insertGoal(Map<String, dynamic> goal) async {
  Database db = await _getDatabase();
  Map<String, dynamic> values = {
    'subject': goal['subject'],
    'hours': goal['hours'],
    'done': goal['done'] == true ? 1 : 0,
  };
  return await db.insert('goals', values);
}

// LOGIC: This reads all saved goals and changes 1 and 0 back to true or false.
Future<List<Map<String, dynamic>>> getGoals() async {
  Database db = await _getDatabase();
  List<Map<String, dynamic>> rows = await db.query('goals');
  return rows.map((row) {
    return <String, dynamic>{
      'id': row['id'],
      'subject': row['subject'],
      'hours': row['hours'],
      'done': row['done'] == 1,
    };
  }).toList();
}

// LOGIC: This changes the done value of one goal using its id.
Future<int> updateGoal(int id, bool done) async {
  Database db = await _getDatabase();
  return await db.update(
    'goals',
    {'done': done ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );
}

// LOGIC: This deletes one goal using its id.
Future<int> deleteGoal(int id) async {
  Database db = await _getDatabase();
  return await db.delete(
    'goals',
    where: 'id = ?',
    whereArgs: [id],
  );
}
