import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/folder.dart';

class FolderRepository {
  final db = DatabaseHelper.I.db;

  Future<List<Folder>> getAllFolders() async {
    final rows = await db.query(DatabaseHelper.tFolders, orderBy: 'name ASC');
    return rows.map(Folder.fromMap).toList();
  }

  Future<Folder?> getFolder(int id) async {
    final rows = await db.query(
      DatabaseHelper.tFolders,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Folder.fromMap(rows.first);
  }

  Future<int> insertFolder(Folder folder) async =>
      db.insert(DatabaseHelper.tFolders, folder.toMap());

  Future<int> updateFolder(Folder folder) async =>
      db.update(DatabaseHelper.tFolders, folder.toMap(),
          where: 'id = ?', whereArgs: [folder.id]);

  Future<int> deleteFolder(int id) async =>
      db.delete(DatabaseHelper.tFolders, where: 'id = ?', whereArgs: [id]);

  Future<int> countCardsInFolder(int folderId) async {
    final res = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DatabaseHelper.tCards} WHERE ${DatabaseHelper.cFolderId} = ?',
      [folderId],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<void> updatePreviewFromFirstCard(int folderId) async {
    final rows = await db.query(
      DatabaseHelper.tCards,
      where: '${DatabaseHelper.cFolderId} = ?',
      whereArgs: [folderId],
      orderBy: 'id ASC',
      limit: 1,
    );
    final preview = rows.isEmpty ? null : rows.first[DatabaseHelper.cImageUrl] as String?;
    await db.update(
      DatabaseHelper.tFolders,
      {DatabaseHelper.fPreviewImage: preview},
      where: 'id = ?',
      whereArgs: [folderId],
    );
  }
}
