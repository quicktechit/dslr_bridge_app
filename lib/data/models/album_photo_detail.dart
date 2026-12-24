import 'photo_record.dart';

/// Data model representing an Album Photo Detail item from API `/studio/events/ds/photos/`.
class AlbumPhotoDetail {
  const AlbumPhotoDetail({
    required this.id,
    required this.originalFilename,
    required this.contentType,
    required this.fileSizeBytes,
    required this.width,
    required this.height,
    required this.previewUrl,
    required this.thumbnailUrl,
    required this.sortOrder,
    required this.isCover,
    required this.faceIndexStatus,
    required this.facesDetected,
    this.createdAt,
  });

  final String id;
  final String originalFilename;
  final String contentType;
  final int fileSizeBytes;
  final int width;
  final int height;
  final String previewUrl;
  final String thumbnailUrl;
  final int sortOrder;
  final bool isCover;
  final String faceIndexStatus;
  final int facesDetected;
  final DateTime? createdAt;

  factory AlbumPhotoDetail.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val);
      }
      return null;
    }

    return AlbumPhotoDetail(
      id: (json['id'] ?? '').toString(),
      originalFilename: (json['original_filename'] ?? '').toString(),
      contentType: (json['content_type'] ?? '').toString(),
      fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt() ?? 0,
      width: (json['width'] as num?)?.toInt() ?? 0,
      height: (json['height'] as num?)?.toInt() ?? 0,
      previewUrl: (json['preview_url'] ?? '').toString(),
      thumbnailUrl: (json['thumbnail_url'] ?? '').toString(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isCover: json['is_cover'] == true,
      faceIndexStatus: (json['face_index_status'] ?? '').toString(),
      facesDetected: (json['faces_detected'] as num?)?.toInt() ?? 0,
      createdAt: parseDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'original_filename': originalFilename,
        'content_type': contentType,
        'file_size_bytes': fileSizeBytes,
        'width': width,
        'height': height,
        'preview_url': previewUrl,
        'thumbnail_url': thumbnailUrl,
        'sort_order': sortOrder,
        'is_cover': isCover,
        'face_index_status': faceIndexStatus,
        'faces_detected': facesDetected,
        'created_at': createdAt?.toIso8601String(),
      };

  /// Converts this [AlbumPhotoDetail] to a local [PhotoRecord] for UI presentation and local database persistence
  PhotoRecord toPhotoRecord({int? albumId}) {
    final date = createdAt ?? DateTime.now();
    final name = originalFilename.isNotEmpty ? originalFilename : 'photo_$id.jpg';
    return PhotoRecord(
      fileName: name,
      localPath: '',
      thumbnailPath: null,
      fileSize: fileSizeBytes,
      dateTaken: date,
      source: PhotoSource.usb,
      status: PhotoStatus.uploaded,
      dedupKey: 'remote_$id',
      createdAt: date,
      albumId: albumId,
      remoteId: id,
      remoteThumbnailUrl: thumbnailUrl.isNotEmpty ? thumbnailUrl : null,
      remotePreviewUrl: previewUrl.isNotEmpty ? previewUrl : null,
      width: width,
      height: height,
      isCover: isCover,
      faceIndexStatus: faceIndexStatus.isNotEmpty ? faceIndexStatus : null,
      facesDetected: facesDetected,
    );
  }
}

/// Paginated fetch result for album photos from `/studio/events/ds/photos/`
class AlbumPhotoFetchResult {
  const AlbumPhotoFetchResult({
    required this.count,
    this.next,
    this.previous,
    required this.photos,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<AlbumPhotoDetail> photos;
}
