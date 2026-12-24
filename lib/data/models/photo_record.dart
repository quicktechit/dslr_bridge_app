import '../../core/utils/file_types.dart';

/// Where a photo came from. Stored in the DB as `usb`, `ptpip` or `ftp`.
enum PhotoSource {
  usb,
  ptpip,
  ftp;

  String get dbValue => name;

  String get label {
    switch (this) {
      case PhotoSource.usb:
        return 'USB';
      case PhotoSource.ptpip:
        return 'Wi-Fi';
      case PhotoSource.ftp:
        return 'FTP';
    }
  }

  static PhotoSource fromDb(String value) => PhotoSource.values.firstWhere(
        (s) => s.name == value,
        orElse: () => PhotoSource.usb,
      );
}

/// STAGED -> QUEUED -> UPLOADING -> UPLOADED | FAILED
enum PhotoStatus {
  staged,
  queued,
  uploading,
  uploaded,
  failed;

  String get dbValue => name.toUpperCase();

  static PhotoStatus fromDb(String value) => PhotoStatus.values.firstWhere(
        (s) => s.dbValue == value,
        orElse: () => PhotoStatus.staged,
      );
}

class PhotoRecord {
  const PhotoRecord({
    this.id,
    required this.fileName,
    required this.localPath,
    this.thumbnailPath,
    required this.fileSize,
    required this.dateTaken,
    required this.source,
    this.status = PhotoStatus.staged,
    required this.dedupKey,
    this.errorMessage,
    required this.createdAt,
    this.albumId,
  });

  final int? id;
  final String fileName;

  /// Empty once the local copy has been cleared after a successful upload.
  final String localPath;
  final String? thumbnailPath;
  final int fileSize;
  final DateTime dateTaken;
  final PhotoSource source;
  final PhotoStatus status;
  final String dedupKey;
  final String? errorMessage;
  final DateTime createdAt;
  final int? albumId;

  String get formatBadge => _badge(fileName);
  bool get isRaw => isRawFile(fileName);
  bool get canPreviewOriginal => isDisplayableImage(fileName);

  /// Photos the user is allowed to push to the backend right now.
  bool get isUploadable =>
      status == PhotoStatus.staged || status == PhotoStatus.failed;

  PhotoRecord copyWith({
    int? id,
    String? localPath,
    String? thumbnailPath,
    PhotoStatus? status,
    String? errorMessage,
    bool clearError = false,
    int? albumId,
    bool clearAlbum = false,
  }) {
    return PhotoRecord(
      id: id ?? this.id,
      fileName: fileName,
      localPath: localPath ?? this.localPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      fileSize: fileSize,
      dateTaken: dateTaken,
      source: source,
      status: status ?? this.status,
      dedupKey: dedupKey,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      createdAt: createdAt,
      albumId: clearAlbum ? null : (albumId ?? this.albumId),
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'file_name': fileName,
        'local_path': localPath,
        'thumbnail_path': thumbnailPath,
        'file_size': fileSize,
        'date_taken': dateTaken.millisecondsSinceEpoch,
        'source': source.dbValue,
        'status': status.dbValue,
        'dedup_key': dedupKey,
        'error_message': errorMessage,
        'created_at': createdAt.millisecondsSinceEpoch,
        'album_id': albumId,
      };

  factory PhotoRecord.fromMap(Map<String, Object?> map) {
    return PhotoRecord(
      id: map['id'] as int?,
      fileName: map['file_name'] as String,
      localPath: (map['local_path'] as String?) ?? '',
      thumbnailPath: map['thumbnail_path'] as String?,
      fileSize: (map['file_size'] as num).toInt(),
      dateTaken: DateTime.fromMillisecondsSinceEpoch(
        (map['date_taken'] as num).toInt(),
      ),
      source: PhotoSource.fromDb(map['source'] as String),
      status: PhotoStatus.fromDb(map['status'] as String),
      dedupKey: map['dedup_key'] as String,
      errorMessage: map['error_message'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as num).toInt(),
      ),
      albumId: map['album_id'] as int?,
    );
  }
}

String _badge(String name) => formatBadge(name);
