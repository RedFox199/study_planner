import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// LOGIC: This holds the open databse so we only open the file once.
Database? _myDb;

// LOGIC: This opens goals.db and creates the table on the first run.
Future<void> initDatabase() async {
  _myDb = await openDatabase(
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

// LOGIC: This gives back the open databse, opening it if needed.
Future<Database> _getDb() async {
  if (_myDb != null) {
    return _myDb!;
  }
  await initDatabase();
  return _myDb!;
}

// LOGIC: This saves one goal and returns its new id.
Future<int> insertGoal(Map<String, dynamic> goalMap) async {
  Database db = await _getDb();
  Map<String, dynamic> goalData = {
    'subject': goalMap['subject'],
    'hours': goalMap['hours'],
    'done': goalMap['done'] == true ? 1 : 0,
  };
  return await db.insert('goals', goalData);
}

// LOGIC: This funtion reads all saved goals and changes 1 and 0 back to true or false.
Future<List<Map<String, dynamic>>> getGoals() async {
  Database db = await _getDb();
  List<Map<String, dynamic>> rows = await db.query('goals');
  return rows.map((dbRow) {
    return <String, dynamic>{
      'id': dbRow['id'],
      'subject': dbRow['subject'],
      'hours': dbRow['hours'],
      'done': dbRow['done'] == 1,
    };
  }).toList();
}

// LOGIC: This changes the done value of one goal using its id.
Future<int> updateGoal(int id, bool done) async {
  Database db = await _getDb();
  return await db.update(
    'goals',
    {'done': done ? 1 : 0},
    where: 'id = ?',
    whereArgs: [id],
  );
}

// LOGIC: This delets one goal using its id.
Future<int> deleteGoal(int id) async {
  Database db = await _getDb();
  return await db.delete(
    'goals',
    where: 'id = ?',
    whereArgs: [id],
  );
}
