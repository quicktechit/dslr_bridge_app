import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../app/api_list.dart';
import '../data/models/album_photo_detail.dart';
import '../data/models/create_album_request.dart';
import '../data/models/public_album.dart';

/// Service responsible for communicating with Backend Album APIs (e.g. `/api/v1/public/albums/`).
class AlbumService {
  AlbumService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                headers: {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: true,
        responseBody: true,
        error: true,
        logPrint: (object) => debugPrint('[API] $object'),
      ),
    );
  }

  final Dio _dio;

  /// Fetches public albums list from API endpoint `/api/v1/public/albums/`
  Future<PublicAlbumFetchResult> fetchPublicAlbums({
    String? baseUrl,
    int page = 1,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');

    final targetUrl = '$cleanBase${ApiList.publicAlbums}';
    debugPrint('[AlbumService] GET Public Albums API URL: $targetUrl (page=$page)');

    try {
      final response = await _dio.get<dynamic>(
        targetUrl,
        queryParameters: page > 1 ? {'page': page} : null,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        if (data is Map<String, dynamic> || data is Map) {
          final map = (data is Map<String, dynamic>)
              ? data
              : (data as Map).cast<String, dynamic>();
          final count = (map['count'] as num?)?.toInt() ?? 0;
          final next = map['next'] as String?;
          final previous = map['previous'] as String?;
          final rawResults = map['results'];

          List<PublicAlbum> albums = [];
          if (rawResults is List) {
            albums = rawResults
                .whereType<Map>()
                .map((item) => PublicAlbum.fromJson(item.cast<String, dynamic>()))
                .toList();
          }

          return PublicAlbumFetchResult(
            count: count,
            next: next,
            previous: previous,
            albums: albums,
          );
        } else if (data is List) {
          final albums = data
              .whereType<Map>()
              .map((item) => PublicAlbum.fromJson(item.cast<String, dynamic>()))
              .toList();
          return PublicAlbumFetchResult(
            count: albums.length,
            albums: albums,
          );
        }
      }
      return const PublicAlbumFetchResult(count: 0, albums: []);
    } on DioException catch (e) {
      debugPrint('[AlbumService] fetchPublicAlbums DioException: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('[AlbumService] fetchPublicAlbums error: $e');
      rethrow;
    }
  }

  /// Creates or fetches an album via POST `/api/v1/public/albums/get-or-create/`
  Future<PublicAlbum> createOrGetAlbum(
    CreateAlbumRequest request, {
    String? baseUrl,
    String? token,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');

    final targetUrl = '$cleanBase${ApiList.publicAlbumsGetOrCreate}';
    debugPrint('[AlbumService] POST Get-or-Create Album API URL: $targetUrl');

    final Options options = Options(
      headers: {
        if (token != null && token.trim().isNotEmpty)
          'Authorization': token.toLowerCase().startsWith('bearer ') ? token.trim() : 'Bearer ${token.trim()}',
      },
    );

    try {
      final response = await _dio.post<dynamic>(
        targetUrl,
        data: request.toJson(),
        options: options,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        if (data is Map<String, dynamic> || data is Map) {
          final map = (data is Map<String, dynamic>)
              ? data
              : (data as Map).cast<String, dynamic>();
          return PublicAlbum.fromJson(map);
        }
      }
      throw Exception('Failed to create or get album (HTTP ${response.statusCode})');
    } on DioException catch (e) {
      debugPrint('[AlbumService] createOrGetAlbum DioException: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('[AlbumService] createOrGetAlbum error: $e');
      rethrow;
    }
  }

  /// Fetches photo details for a specific event/album from API endpoint `/studio/events/{slug}/photos/`
  Future<AlbumPhotoFetchResult> fetchAlbumPhotos({
    String? baseUrl,
    required String slug,
    int page = 1,
    String? token,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');
    final cleanSlug = Uri.encodeComponent(slug.trim());

    final targetUrl = '$cleanBase${ApiList.studioEventPhotos(cleanSlug)}';
    debugPrint('[AlbumService] GET Album Photos API URL: $targetUrl (page=$page)');

    final queryParams = <String, dynamic>{
      if (page > 1) 'page': page,
    };

    final Options options = Options(
      headers: {
        if (token != null && token.trim().isNotEmpty)
          'Authorization': token.toLowerCase().startsWith('bearer ') ? token.trim() : 'Bearer ${token.trim()}',
      },
    );

    try {
      final response = await _dio.get<dynamic>(
        targetUrl,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
        options: options,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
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
      }
      return const AlbumPhotoFetchResult(count: 0, photos: []);
    } on DioException catch (e) {
      debugPrint('[AlbumService] fetchAlbumPhotos DioException: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('[AlbumService] fetchAlbumPhotos error: $e');
      rethrow;
    }
  }

  /// Uploads photo files directly to an event album by [slug].
  /// Endpoint: POST `/api/v1/studio/events/{slug}/photos/upload/`
  /// Auth: `Authorization: Bearer <token>`
  /// Content-Type: `multipart/form-data`
  /// Form fields:
  ///   - `files` (required): one or more image files
  ///   - `sort_order` (optional, default 0)
  ///   - `is_cover` (optional, default false)
  Future<Map<String, dynamic>> uploadPhotosToEvent({
    required String slug,
    required List<File> files,
    String? baseUrl,
    String? token,
    int sortOrder = 0,
    bool isCover = false,
    void Function(int sent, int total)? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');
    final cleanSlug = Uri.encodeComponent(slug.trim());
    final targetUrl = '$cleanBase${ApiList.studioEventPhotosUpload(cleanSlug)}';

    final cleanToken = token?.trim();
    final authHeader = (cleanToken != null && cleanToken.isNotEmpty)
        ? (cleanToken.toLowerCase().startsWith('bearer ') ? cleanToken : 'Bearer $cleanToken')
        : null;

    final options = Options(
      headers: {
        if (authHeader != null) 'Authorization': authHeader,
      },
    );

    final formData = FormData();
    for (final file in files) {
      final fileName = file.path.split(Platform.pathSeparator).last;
      formData.files.add(
        MapEntry(
          'files',
          await MultipartFile.fromFile(
            file.path,
            filename: fileName,
          ),
        ),
      );
    }
    formData.fields.add(MapEntry('sort_order', sortOrder.toString()));
    formData.fields.add(MapEntry('is_cover', isCover ? 'true' : 'false'));

    debugPrint('[AlbumService] POST Direct Upload to Event "$slug" at $targetUrl with ${files.length} file(s)');

    try {
      final response = await _dio.post<dynamic>(
        targetUrl,
        data: formData,
        options: options,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return data;
        } else if (data is Map) {
          return data.cast<String, dynamic>();
        }
        return {'status': 'success', 'statusCode': response.statusCode};
      }
      throw Exception('Failed to upload photos to event (HTTP ${response.statusCode})');
    } on DioException catch (e) {
      debugPrint('[AlbumService] uploadPhotosToEvent DioException: ${e.message}');
      final respData = e.response?.data;
      if (respData != null) {
        debugPrint('[AlbumService] Server error body: $respData');
        if (respData is Map && respData.containsKey('detail')) {
          throw Exception(respData['detail'].toString());
        }
      }
      rethrow;
    } catch (e) {
      debugPrint('[AlbumService] uploadPhotosToEvent error: $e');
      rethrow;
    }
  }
}

class PublicAlbumFetchResult {
  const PublicAlbumFetchResult({
    required this.count,
    this.next,
    this.previous,
    required this.albums,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<PublicAlbum> albums;
}
