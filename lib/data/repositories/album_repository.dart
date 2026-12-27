import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../app/api_list.dart';
import '../../services/api_service.dart';
import '../local/database_helper.dart';
import '../models/album_photo_detail.dart';
import '../models/album_record.dart';
import '../models/create_album_request.dart';
import '../models/event_qr_link.dart';
import '../models/public_album.dart';

class AlbumRepository {
  AlbumRepository({DatabaseHelper? helper, ApiService? apiService, Dio? dio})
      : _helper = helper ?? DatabaseHelper(),
        _apiService = apiService ?? ApiService(dio: dio);

  final DatabaseHelper _helper;
  final ApiService _apiService;

  ApiService get apiService => _apiService;

  // ==========================================
  // 💾 LOCAL DATABASE OPERATIONS
  // ==========================================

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

  // ==========================================
  // 📡 REMOTE API OPERATIONS
  // ==========================================

  /// Fetches public albums list from API endpoint `/api/v1/public/albums/my-albums/`
  Future<PaginatedPublicAlbums> fetchPublicAlbums({
    String? baseUrl,
    int page = 1,
  }) async {
    try {
      final data = await _apiService.get(
        ApiList.publicAlbums,
        queryParameters: {'page': page},
      );

      if (data != null) {
        return PaginatedPublicAlbums.fromJson(data);
      }
      return const PaginatedPublicAlbums(count: 0, albums: []);
    } catch (e) {
      debugPrint('[AlbumRepository] fetchPublicAlbums error: $e');
      rethrow;
    }
  }

  /// Creates or fetches an album via POST `/api/v1/public/albums/get-or-create/`
  Future<PublicAlbum> createOrGetAlbum(
    CreateAlbumRequest request, {
    String? baseUrl,
  }) async {
    try {
      final data = await _apiService.post(
        ApiList.publicAlbumsGetOrCreate,
        data: request.toJson(),
      );

      if (data is Map<String, dynamic> || data is Map) {
        final map = (data is Map<String, dynamic>)
            ? data
            : (data as Map).cast<String, dynamic>();
        return PublicAlbum.fromJson(map);
      }
      throw Exception('Failed to create or get album');
    } catch (e) {
      debugPrint('[AlbumRepository] createOrGetAlbum error: $e');
      rethrow;
    }
  }

  /// Fetches photo details for a specific event/album from API endpoint `/studio/events/{slug}/photos/`
  Future<AlbumPhotoFetchResult> fetchAlbumPhotos({
    String? baseUrl,
    required String slug,
    int page = 1,
  }) async {
    final cleanSlug = Uri.encodeComponent(slug.trim());
    final queryParams = <String, dynamic>{
      if (page > 1) 'page': page,
    };

    try {
      final data = await _apiService.get(
        ApiList.studioEventPhotos(cleanSlug),
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (data is Map<String, dynamic> || data is Map) {
        final map = (data is Map<String, dynamic>)
            ? data
            : (data as Map).cast<String, dynamic>();
        final count = (map['count'] as num?)?.toInt() ?? 0;
        final next = map['next'] as String?;
        final previous = map['previous'] as String?;
        final rawResults = map['results'];

        List<AlbumPhotoDetail> photos = [];
        if (rawResults is List) {
          photos = rawResults
              .whereType<Map>()
              .map((item) => AlbumPhotoDetail.fromJson(item.cast<String, dynamic>()))
              .toList();
        }

        return AlbumPhotoFetchResult(
          count: count,
          next: next,
          previous: previous,
          photos: photos,
        );
      } else if (data is List) {
        final photos = data
            .whereType<Map>()
            .map((item) => AlbumPhotoDetail.fromJson(item.cast<String, dynamic>()))
            .toList();
        return AlbumPhotoFetchResult(
          count: photos.length,
          photos: photos,
        );
      }
      return const AlbumPhotoFetchResult(count: 0, photos: []);
    } catch (e) {
      debugPrint('[AlbumRepository] fetchAlbumPhotos error: $e');
      rethrow;
    }
  }

  /// Uploads photo files directly to an event album by [slug].
  /// Endpoint: POST `/api/v1/studio/events/{slug}/photos/upload/`
  Future<Map<String, dynamic>> uploadPhotosToEvent({
    required String slug,
    required List<File> files,
    String? baseUrl,
    int sortOrder = 0,
    bool isCover = false,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final cleanSlug = Uri.encodeComponent(slug.trim());

    try {
      final data = await _apiService.upload(
        ApiList.studioEventPhotosUpload(cleanSlug),
        multipleFiles: files,
        fileKey: 'files',
        fields: {
          'sort_order': sortOrder.toString(),
          'is_cover': isCover ? 'true' : 'false',
        },
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );

      if (data is Map<String, dynamic>) {
        return data;
      } else if (data is Map) {
        return data.cast<String, dynamic>();
      }
      return {'status': 'success'};
    } catch (e) {
      debugPrint('[AlbumRepository] uploadPhotosToEvent error: $e');
      rethrow;
    }
  }

  /// Fetches QR links list for a specific event from API endpoint `/api/v1/events/{eventId}/qr-links/`
  Future<List<EventQrLink>> fetchEventQrLinks(String eventId) async {
    final cleanId = Uri.encodeComponent(eventId.trim());
    try {
      final data = await _apiService.get(ApiList.studioEventQrLinks(cleanId));

      if (data is List) {
        return data
            .whereType<Map>()
            .map((item) => EventQrLink.fromJson(item.cast<String, dynamic>()))
            .toList();
      }
      return const [];
    } catch (e) {
      debugPrint('[AlbumRepository] fetchEventQrLinks error: $e');
      rethrow;
    }
  }

  /// Creates a new QR link for an event with [expiresInMinutes] (default 1440)
  /// Endpoint: POST `/api/v1/events/{eventId}/qr-links/`
  Future<EventQrLink> createEventQrLink({
    required String eventId,
    int expiresInMinutes = 1440,
  }) async {
    final cleanId = Uri.encodeComponent(eventId.trim());
    try {
      final data = await _apiService.post(
        ApiList.studioEventQrLinks(cleanId),
        data: {
          'expires_in_minutes': expiresInMinutes,
        },
      );

      if (data is Map<String, dynamic>) {
        return EventQrLink.fromJson(data);
      } else if (data is Map) {
        return EventQrLink.fromJson(data.cast<String, dynamic>());
      }
      throw Exception('Invalid response format when creating QR link');
    } catch (e) {
      debugPrint('[AlbumRepository] createEventQrLink error: $e');
      rethrow;
    }
  }

  /// Revokes an event QR link by ID
  Future<void> revokeEventQrLink({
    required String eventId,
    required int linkId,
  }) async {
    final cleanId = Uri.encodeComponent(eventId.trim());
    try {
      await _apiService.post('/events/$cleanId/qr-links/$linkId/revoke/');
    } catch (_) {
      try {
        await _apiService.delete('/events/$cleanId/qr-links/$linkId/');
      } catch (e) {
        debugPrint('[AlbumRepository] revokeEventQrLink error: $e');
        rethrow;
      }
    }
  }
}

typedef AlbumService = AlbumRepository;
typedef PublicAlbumFetchResult = PaginatedPublicAlbums;
