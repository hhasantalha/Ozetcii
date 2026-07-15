import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'ozetcii.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) {
        // Yeni sütunlar eklendi: phone ve email
        return db.execute(
          "CREATE TABLE summaries(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, speakers TEXT, transcription TEXT, summary TEXT, keywords TEXT, date TEXT, phone TEXT, email TEXT)",
        );
      },
    );
  }

  Future<void> insertSummary(Map<String, dynamic> data) async {
    final db = await database;
    await db.insert('summaries', data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final db = await database;
    return await db.query('summaries', orderBy: "id DESC");
  }

  Future<void> deleteSummary(int id) async {
    final db = await database;
    await db.delete('summaries', where: 'id = ?', whereArgs: [id]);
  }
}