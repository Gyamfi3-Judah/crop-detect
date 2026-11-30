import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/app_models.dart';

class LocalStore {
  LocalStore._();

  static final LocalStore instance = LocalStore._();
  Database? _database;

  Future<Database> get _db async {
    if (_database != null) return _database!;
    final directory = await getApplicationDocumentsDirectory();
    _database = await openDatabase(
      path.join(directory.path, 'agrisight.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE scans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            image_path TEXT NOT NULL,
            label TEXT NOT NULL,
            confidence REAL NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  Future<int> saveScan(ScanRecord scan) async {
    final db = await _db;
    return db.insert('scans', {
      'image_path': scan.imagePath,
      'label': scan.label,
      'confidence': scan.confidence,
      'created_at': scan.createdAt.toIso8601String(),
    });
  }

  Future<List<ScanRecord>> loadScans() async {
    final db = await _db;
    final rows = await db.query('scans', orderBy: 'created_at DESC');
    return rows
        .map(
          (row) => ScanRecord(
            id: row['id']! as int,
            imagePath: row['image_path']! as String,
            label: row['label']! as String,
            confidence: (row['confidence']! as num).toDouble(),
            createdAt: DateTime.parse(row['created_at']! as String),
          ),
        )
        .toList();
  }

  Future<FarmerProfile?> loadProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final size = preferences.getDouble('farm_size_hectares');
    if (size == null) return null;
    return FarmerProfile(
      farmSizeHectares: size,
      language: AdvisoryLanguage.fromCode(preferences.getString('language')),
    );
  }

  Future<void> saveProfile(FarmerProfile profile) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(
      'farm_size_hectares',
      profile.farmSizeHectares,
    );
    await preferences.setString('language', profile.language.code);
  }
}
