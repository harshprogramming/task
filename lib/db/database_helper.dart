import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper I = DatabaseHelper._();

  static const dbName = 'card_organizer.db';
  static const dbVersion = 1;

  // tables
  static const tFolders = 'folders';
  static const tCards = 'cards';

  // folders columns
  static const fId = 'id';
  static const fName = 'name';
  static const fPreviewImage = 'previewImage';
  static const fCreatedAt = 'createdAt';

  // cards columns
  static const cId = 'id';
  static const cName = 'name';
  static const cSuit = 'suit';
  static const cImageUrl = 'imageUrl';   // asset path here
  static const cImageBytes = 'imageBytes'; // unused (for optional base64)
  static const cFolderId = 'folderId';
  static const cCreatedAt = 'createdAt';

  late Database _db;
  Database get db => _db;

  Future<void> init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, dbName);
    _db = await openDatabase(path, version: dbVersion, onCreate: _onCreate);
    await _prepopulateIfEmpty();
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tFolders (
        $fId INTEGER PRIMARY KEY AUTOINCREMENT,
        $fName TEXT NOT NULL,
        $fPreviewImage TEXT,
        $fCreatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tCards (
        $cId INTEGER PRIMARY KEY AUTOINCREMENT,
        $cName TEXT NOT NULL,
        $cSuit TEXT NOT NULL,
        $cImageUrl TEXT,
        $cImageBytes TEXT,
        $cFolderId INTEGER,
        $cCreatedAt TEXT NOT NULL,
        FOREIGN KEY ($cFolderId) REFERENCES $tFolders($fId) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _prepopulateIfEmpty() async {
    // seed folders
    final fCount = Sqflite.firstIntValue(
      await _db.rawQuery('SELECT COUNT(*) FROM $tFolders'),
    ) ??
        0;
    if (fCount == 0) {
      final now = DateTime.now().toIso8601String();
      for (final suit in ['Hearts', 'Spades', 'Diamonds', 'Clubs']) {
        await _db.insert(tFolders, {
          fName: suit,
          fPreviewImage: null,
          fCreatedAt: now,
        });
      }
    }

    // seed cards (J/Q/K only) with local asset paths
    final cCount = Sqflite.firstIntValue(
      await _db.rawQuery('SELECT COUNT(*) FROM $tCards'),
    ) ??
        0;
    if (cCount == 0) {
      final now = DateTime.now().toIso8601String();
      const suits = ['Hearts', 'Spades', 'Diamonds', 'Clubs'];
      const ranks = ['Jack', 'Queen', 'King'];

      String assetFor(String rank, String suit) {
        final r = rank[0].toLowerCase(); // j/q/k
        final s = suit.toLowerCase();
        if (s.startsWith('heart')) return 'assets/cards/${r}_heart.jpg';
        if (s.startsWith('spade')) return 'assets/cards/${r}_spade.jpg';
        if (s.startsWith('club')) return 'assets/cards/${r}_club.jpg';
        if (s.startsWith('diamond')) return 'assets/cards/${r}_diamond.jpg';
        return 'assets/cards/${r}_spade.jpg'; // fallback
      }

      for (final suit in suits) {
        for (final rank in ranks) {
          await _db.insert(tCards, {
            cName: '$rank of $suit',
            cSuit: suit,
            cImageUrl: assetFor(rank, suit),
            cImageBytes: null,
            cFolderId: null, // unassigned initially
            cCreatedAt: now,
          });
        }
      }
    }
  }
}
