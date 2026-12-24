import 'dart:io';

import 'package:dio/dio.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/file_types.dart';
import '../data/models/photo_record.dart';

enum UploadMode {
  /// Presigned URL for big files, multipart for small ones.
  auto,
  presigned,
  multipart;

  String get label {
    switch (this) {
      case UploadMode.auto:
        return 'Auto';
      case UploadMode.presigned:
        return 'Presigned';
      case UploadMode.multipart:
        return 'Multipart';
    }
  }

  static UploadMode fromName(String? name) => UploadMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => UploadMode.auto,
      );
}

class UploadConfig {
  const UploadConfig({
    required this.baseUrl,
    this.token,
    this.mode = UploadMode.auto,
  });

  final String baseUrl;
  final String? token;
  final UploadMode mode;
}

class UploadFailure implements Exception {
  const UploadFailure(this.message, {this.cancelled = false});

  final String message;
  final bool cancelled;

  @override
  String toString() => message;
}

/// Sends staged files to the backend.
///
/// Backend contract (see README):
/// * `POST /uploads/presign`        -> `{ uploadId, url, headers? }`
/// * `PUT  <presigned url>`         -> raw bytes straight to S3/R2/GCS
/// * `POST /uploads/{id}/confirm`
/// * `POST /uploads` (multipart)    -> small-file fallback
class UploadService {
  UploadService()
      : _api = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 30),
          ),
        ),
        // Separate client: no auth header must leak to the storage provider.
        _storage = Dio(
          BaseOptions(connectTimeout: const Duration(seconds: 20)),
        );

  final Dio _api;
  final Dio _storage;

  Future<void> upload(
    PhotoRecord photo,
    UploadConfig config, {
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final file = File(photo.localPath);
    if (photo.localPath.isEmpty || !await file.exists()) {
      throw const UploadFailure('The local file is missing.');
    }

    final usePresigned = switch (config.mode) {
      UploadMode.presigned => true,
      UploadMode.multipart => false,
      UploadMode.auto => photo.fileSize > AppConstants.presignThresholdBytes,
    };

    try {
      if (usePresigned) {
        await _uploadPresigned(photo, file, config, onProgress, cancelToken);
      } else {
        await _uploadMultipart(photo, config, onProgress, cancelToken);
      }
      onProgress(1);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        throw const UploadFailure('Cancelled', cancelled: true);
      }
      throw UploadFailure(_describe(e));
    }
  }

  Future<void> _uploadPresigned(
    PhotoRecord photo,
    File file,
    UploadConfig config,
    void Function(double) onProgress,
    CancelToken? cancelToken,
  ) async {
    final presign = await _api.post<Map<String, dynamic>>(
      _url(config, '/uploads/presign'),
      data: {
        'fileName': photo.fileName,
        'fileSize': photo.fileSize,
        'contentType': contentTypeFor(photo.fileName),
        'dedupKey': photo.dedupKey,
        'source': photo.source.dbValue,
        'dateTaken': photo.dateTaken.toIso8601String(),
      },
      options: _options(config),
      cancelToken: cancelToken,
    );

    final body = presign.data ?? const <String, dynamic>{};
    final uploadId = (body['uploadId'] ?? body['id'])?.toString();
    final url = (body['url'] ?? body['uploadUrl'])?.toString();
    if (uploadId == null || url == null) {
      throw const UploadFailure('Unexpected response from /uploads/presign.');
    }

    final headers = <String, dynamic>{
      if (body['headers'] is Map)
        ...(body['headers'] as Map).map(
          (key, value) => MapEntry(key.toString(), value),
        ),
    };
    headers.putIfAbsent(
      Headers.contentTypeHeader,
      () => contentTypeFor(photo.fileName),
    );
    headers[Headers.contentLengthHeader] = photo.fileSize;

    await _storage.put<void>(
      url,
      data: file.openRead(),
      options: Options(headers: headers),
      cancelToken: cancelToken,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress(sent / total * 0.98);
      },
    );

    await _api.post<void>(
      _url(config, '/uploads/$uploadId/confirm'),
      data: {'fileSize': photo.fileSize, 'dedupKey': photo.dedupKey},
      options: _options(config),
      cancelToken: cancelToken,
    );
  }

  Future<void> _uploadMultipart(
    PhotoRecord photo,
    UploadConfig config,
    void Function(double) onProgress,
    CancelToken? cancelToken,
  ) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        photo.localPath,
        filename: photo.fileName,
      ),
      'dedupKey': photo.dedupKey,
      'source': photo.source.dbValue,
      'dateTaken': photo.dateTaken.toIso8601String(),
    });

    await _api.post<void>(
      _url(config, '/uploads'),
      data: form,
      options: _options(config),
      cancelToken: cancelToken,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress(sent / total);
      },
    );
  }

  String _url(UploadConfig config, String path) {
    final base = config.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return '$base$path';
  }

  Options _options(UploadConfig config) {
    final token = config.token?.trim();
    final authHeader = (token != null && token.isNotEmpty)
        ? (token.toLowerCase().startsWith('bearer ') ? token : 'Bearer $token')
        : null;
    return Options(
      headers: {
        if (authHeader != null) 'Authorization': authHeader,
      },
    );
  }

  String _describe(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The server took too long to respond.';
      case DioExceptionType.connectionError:
        return 'No connection to the server.';
      case DioExceptionType.badResponse:
        return 'Server error (HTTP ${e.response?.statusCode}).';
      default:
        return e.message ?? 'Upload failed.';
    }
  }
}
