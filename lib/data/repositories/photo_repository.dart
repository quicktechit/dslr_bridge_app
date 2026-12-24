import 'package:sqflite/sqflite.dart';

import '../local/database_helper.dart';
import '../models/photo_record.dart';

/// All SQL for photo records lives here.
class PhotoRepository {
  PhotoRepository(this._helper);

  final DatabaseHelper _helper;

  static const String _table = DatabaseHelper.photosTable;

  Future<bool> existsByDedupKey(String key) async {
    final db = await _helper.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM $_table WHERE dedup_key = ?',
      [key],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  /// Inserts the record, or returns null when its dedup key already exists.
  Future<PhotoRecord?> insertIfNew(PhotoRecord record) async {
    if (await existsByDedupKey(record.dedupKey)) return null;
    final db = await _helper.database;
    try {
      final id = await db.insert(_table, record.toMap());
      return record.copyWith(id: id);
    } on DatabaseException {
      // The unique index caught a race.
      return null;
    }
  }

  /// Photos that still have a local copy, newest first.
  Future<List<PhotoRecord>> visiblePhotos() async {
    final db = await _helper.database;
    final rows = await db.query(
      _table,
      where: "local_path != ''",
      orderBy: 'date_taken DESC, id DESC',
    );
    return rows.map(PhotoRecord.fromMap).toList();
  }

  Future<void> updateStatus(
    List<int> ids,
    PhotoStatus status, {
    String? error,
  }) async {
    if (ids.isEmpty) return;
    final db = await _helper.database;
    await db.update(
      _table,
      {'status': status.dbValue, 'error_message': error},
      where: 'id IN (${_placeholders(ids.length)})',
      whereArgs: ids,
    );
  }

  /// Puts photos that were queued/uploading (e.g. after a cancel) back to STAGED.
  Future<void> resetUnfinished(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _helper.database;
    await db.update(
      _table,
      {'status': PhotoStatus.staged.dbValue},
      where: "id IN (${_placeholders(ids.length)}) "
          "AND status IN ('QUEUED', 'UPLOADING')",
      whereArgs: ids,
    );
  }

  /// Anything left QUEUED/UPLOADING by a crash is marked FAILED on next launch.
  Future<void> recoverInterrupted() async {
    final db = await _helper.database;
    await db.update(
      _table,
      {
        'status': PhotoStatus.failed.dbValue,
        'error_message': 'Upload was interrupted',
      },
      where: "status IN ('QUEUED', 'UPLOADING')",
    );
  }

  Future<void> deleteByIds(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _helper.database;
    await db.delete(
      _table,
      where: 'id IN (${_placeholders(ids.length)})',
      whereArgs: ids,
    );
  }

  /// Keeps the row (so the dedup key survives) but forgets the local files.
  Future<void> markLocalCleared(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _helper.database;
    await db.update(
      _table,
      {'local_path': '', 'thumbnail_path': null},
      where: 'id IN (${_placeholders(ids.length)})',
      whereArgs: ids,
    );
  }

  /// Photos assigned to a specific album (includes both local staged and remote API photos).
  Future<List<PhotoRecord>> photosForAlbum(int albumId) async {
    final db = await _helper.database;
    final rows = await db.query(
      _table,
      where: "(local_path != '' OR remote_id IS NOT NULL OR remote_thumbnail_url IS NOT NULL) AND album_id = ?",
      whereArgs: [albumId],
      orderBy: 'date_taken DESC, id DESC',
    );
    return rows.map(PhotoRecord.fromMap).toList();
  }

  /// Assigns photos to an album.
  Future<void> assignAlbum(List<int> ids, int albumId) async {
    if (ids.isEmpty) return;
    final db = await _helper.database;
    await db.update(
      _table,
      {'album_id': albumId},
      where: 'id IN (${_placeholders(ids.length)})',
      whereArgs: ids,
    );
  }

  /// Unassigns photos from any album.
  Future<void> removeFromAlbum(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _helper.database;
    await db.update(
      _table,
      {'album_id': null},
      where: 'id IN (${_placeholders(ids.length)})',
      whereArgs: ids,
    );
  }

  String _placeholders(int n) => List.filled(n, '?').join(',');
}
