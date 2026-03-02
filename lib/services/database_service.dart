import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/photo.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('photos.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE photos (
        id TEXT PRIMARY KEY,
        path TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        locationName TEXT
      )
    ''');
  }

  Future<int> insertPhoto(Photo photo) async {
    final db = await instance.database;
    return await db.insert('photos', photo.toMap());
  }

  Future<List<Photo>> getAllPhotos() async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query('photos');
    return List.generate(maps.length, (i) {
      return Photo(
        id: maps[i]['id'],
        path: maps[i]['path'],
        latitude: maps[i]['latitude'],
        longitude: maps[i]['longitude'],
        locationName: maps[i]['locationName'],
      );
    });
  }
}

extension PhotoMap on Photo {
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'latitude': latitude,
      'longitude': longitude,
      'locationName': locationName,
    };
  }
}
