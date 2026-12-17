import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalDbHelper {
  static final LocalDbHelper instance = LocalDbHelper._init();
  static Database? _database;

  LocalDbHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('prelove_local.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wishlist_items (
        product_id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        price INTEGER NOT NULL,
        city TEXT NOT NULL,
        condition TEXT NOT NULL,
        image_url TEXT,
        saved_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE product_drafts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        condition TEXT NOT NULL,
        price INTEGER NOT NULL,
        is_negotiable INTEGER NOT NULL DEFAULT 0,
        city TEXT NOT NULL,
        local_image_path TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }
}
