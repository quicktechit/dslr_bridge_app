import 'dart:io';
import 'package:dio/dio.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/file_types.dart';
import '../../services/api_service.dart';
import '../models/photo_record.dart';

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
class UploadRepository {
  UploadRepository({ApiService? apiService})
      : _apiService = apiService ?? ApiService(),
        // Separate client: no auth header must leak to storage provider
        _storage = Dio(
          BaseOptions(connectTimeout: const Duration(seconds: 20)),
        );

  final ApiService _apiService;
  final Dio _storage;

  ApiService get apiService => _apiService;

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
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) {
        throw const UploadFailure('Cancelled', cancelled: true);
      }
      throw UploadFailure(e.toString());
    }
  }

  Future<void> _uploadPresigned(
    PhotoRecord photo,
    File file,
    UploadConfig config,
    void Function(double) onProgress,
    CancelToken? cancelToken,
  ) async {
    final resData = await _apiService.post(
      '/uploads/presign',
      data: {
        'fileName': photo.fileName,
        'fileSize': photo.fileSize,
        'contentType': contentTypeFor(photo.fileName),
        'dedupKey': photo.dedupKey,
        'source': photo.source.dbValue,
        'dateTaken': photo.dateTaken.toIso8601String(),
      },
      cancelToken: cancelToken,
    );

    final body = (resData is Map<String, dynamic>)
        ? resData
        : (resData is Map ? resData.cast<String, dynamic>() : const <String, dynamic>{});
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

    await _apiService.post(
      '/uploads/$uploadId/confirm',
      data: {'fileSize': photo.fileSize, 'dedupKey': photo.dedupKey},
      cancelToken: cancelToken,
    );
  }

  Future<void> _uploadMultipart(
    PhotoRecord photo,
    UploadConfig config,
    void Function(double) onProgress,
    CancelToken? cancelToken,
  ) async {
    await _apiService.upload(
      '/uploads',
      singleFile: File(photo.localPath),
      fileKey: 'file',
      fields: {
        'dedupKey': photo.dedupKey,
        'source': photo.source.dbValue,
        'dateTaken': photo.dateTaken.toIso8601String(),
      },
      cancelToken: cancelToken,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress(sent / total);
      },
    );
  }
}

typedef UploadService = UploadRepository;
