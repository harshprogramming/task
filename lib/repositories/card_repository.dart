import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/card_model.dart';

class CardRepository {
  final db = DatabaseHelper.I.db;

  Future<List<CardModel>> getCardsByFolder(int folderId) async {
    final rows = await db.query(
      DatabaseHelper.tCards,
      where: '${DatabaseHelper.cFolderId} = ?',
      whereArgs: [folderId],
      orderBy: 'id DESC',
    );
    return rows.map(CardModel.fromMap).toList();
  }

  Future<List<CardModel>> getUnassignedCards({String? suit}) async {
    final where = suit == null
        ? '${DatabaseHelper.cFolderId} IS NULL'
        : '${DatabaseHelper.cFolderId} IS NULL AND ${DatabaseHelper.cSuit} = ?';
    final args = suit == null ? [] : [suit];
    final rows = await db.query(
      DatabaseHelper.tCards,
      where: where,
      whereArgs: args,
      orderBy: 'id DESC',
    );
    return rows.map(CardModel.fromMap).toList();
  }

  Future<int> insertCard(CardModel card) async =>
      db.insert(DatabaseHelper.tCards, card.toMap());

  Future<int> updateCard(CardModel card) async =>
      db.update(DatabaseHelper.tCards, card.toMap(),
          where: 'id = ?', whereArgs: [card.id]);

  Future<int> deleteCard(int id) async =>
      db.delete(DatabaseHelper.tCards, where: 'id = ?', whereArgs: [id]);

  Future<int> countInFolder(int folderId) async {
    final res = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DatabaseHelper.tCards} WHERE ${DatabaseHelper.cFolderId} = ?',
      [folderId],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }
}
