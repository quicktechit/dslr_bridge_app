import '../local/database_helper.dart';
import '../models/album_record.dart';
import '../models/public_album.dart';

class AlbumRepository {
  AlbumRepository(this._helper);

  final DatabaseHelper _helper;

  Future<AlbumRecord> createAlbum(AlbumRecord album) async {
    final db = await _helper.database;
    final id = await db.insert('albums', album.toMap());
    return album.copyWith(id: id);
  }

  Future<AlbumRecord> syncPublicAlbum(PublicAlbum publicAlbum) async {
    final db = await _helper.database;
    List<Map<String, Object?>> rows = [];
    if (publicAlbum.slug.isNotEmpty) {
      rows = await db.query('albums', where: 'slug = ?', whereArgs: [publicAlbum.slug]);
    }
    if (rows.isEmpty && publicAlbum.id.isNotEmpty) {
      rows = await db.query('albums', where: 'remote_id = ?', whereArgs: [publicAlbum.id]);
    }
    if (rows.isEmpty && publicAlbum.code.isNotEmpty) {
      rows = await db.query('albums', where: 'code = ?', whereArgs: [publicAlbum.code]);
    }
    if (rows.isEmpty && publicAlbum.displayName.isNotEmpty) {
      rows = await db.query('albums', where: 'name = ?', whereArgs: [publicAlbum.displayName]);
    }

    final record = publicAlbum.toAlbumRecord();
    if (rows.isNotEmpty) {
      final existingId = (rows.first['id'] as num).toInt();
      final updated = record.copyWith(id: existingId);
      await db.update('albums', updated.toMap(), where: 'id = ?', whereArgs: [existingId]);
      return updated;
    } else {
      final id = await db.insert('albums', record.toMap());
      return record.copyWith(id: id);
    }
  }

  Future<List<AlbumRecord>> getAlbums() async {
    final db = await _helper.database;
    final rows = await db.rawQuery('''
      SELECT a.*, 
             COUNT(p.id) as photo_count,
             (SELECT p2.thumbnail_path FROM photos p2 WHERE p2.album_id = a.id AND p2.local_path != '' AND p2.thumbnail_path IS NOT NULL ORDER BY p2.id DESC LIMIT 1) as cover_photo
      FROM albums a
      LEFT JOIN photos p ON p.album_id = a.id AND p.local_path != ''
      GROUP BY a.id
      ORDER BY a.created_at DESC
    ''');

    return rows.map((row) {
      final count = (row['photo_count'] as num?)?.toInt() ?? 0;
      final cover = row['cover_photo'] as String?;
      return AlbumRecord.fromMap(row, photoCount: count, coverPhotoPath: cover);
    }).toList();
  }

  Future<AlbumRecord?> getAlbumById(int id) async {
    final db = await _helper.database;
    final rows = await db.rawQuery('''
      SELECT a.*, 
             COUNT(p.id) as photo_count,
             (SELECT p2.thumbnail_path FROM photos p2 WHERE p2.album_id = a.id AND p2.local_path != '' AND p2.thumbnail_path IS NOT NULL ORDER BY p2.id DESC LIMIT 1) as cover_photo
      FROM albums a
      LEFT JOIN photos p ON p.album_id = a.id AND p.local_path != ''
      WHERE a.id = ?
      GROUP BY a.id
    ''', [id]);

    if (rows.isEmpty) return null;
    final row = rows.first;
    final count = (row['photo_count'] as num?)?.toInt() ?? 0;
    final cover = row['cover_photo'] as String?;
    return AlbumRecord.fromMap(row, photoCount: count, coverPhotoPath: cover);
  }

  Future<void> updateAlbum(AlbumRecord album) async {
    if (album.id == null) return;
    final db = await _helper.database;
    await db.update(
      'albums',
      album.toMap(),
      where: 'id = ?',
      whereArgs: [album.id],
    );
  }

  Future<void> deleteAlbum(int id) async {
    final db = await _helper.database;
    await db.delete('albums', where: 'id = ?', whereArgs: [id]);
    await db.update('photos', {'album_id': null}, where: 'album_id = ?', whereArgs: [id]);
  }
}
