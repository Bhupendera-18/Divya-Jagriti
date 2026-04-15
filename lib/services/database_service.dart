import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/alarm_model.dart';

class DatabaseService {
  static Database? _db;
  static const _dbName = 'divya_jagriti.db';
  static const _tableName = 'alarms';

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY,
            label TEXT NOT NULL,
            hour INTEGER NOT NULL,
            minute INTEGER NOT NULL,
            repeatDays TEXT NOT NULL,
            isEnabled INTEGER NOT NULL DEFAULT 1,
            audioPath TEXT,
            challenges TEXT NOT NULL,
            mathDifficulty INTEGER NOT NULL DEFAULT 1,
            writingPrompt TEXT,
            memorySequence TEXT,
            physicalSteps INTEGER NOT NULL DEFAULT 20
          )
        ''');
      },
    );
  }

  Future<void> insertAlarm(AlarmModel alarm) async {
    final db = await database;
    await db.insert(
      _tableName,
      alarm.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateAlarm(AlarmModel alarm) async {
    final db = await database;
    await db.update(
      _tableName,
      alarm.toMap(),
      where: 'id = ?',
      whereArgs: [alarm.id],
    );
  }

  Future<void> deleteAlarm(int id) async {
    final db = await database;
    await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<AlarmModel>> getAllAlarms() async {
    final db = await database;
    final maps = await db.query(_tableName);
    return maps.map((m) => AlarmModel.fromMap(m)).toList();
  }

  Future<AlarmModel?> getAlarmById(int id) async {
    final db = await database;
    final maps =
        await db.query(_tableName, where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return AlarmModel.fromMap(maps.first);
  }
}
