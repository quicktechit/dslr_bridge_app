import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/dedup.dart';
import '../core/utils/file_types.dart';
import '../data/models/photo_record.dart';
import '../data/repositories/photo_repository.dart';

/// Owns the local staging folder and turns downloaded files into STAGED
/// database records (the step every import source shares).
class StagingService {
  StagingService(this._repository);

  final PhotoRepository _repository;

  Directory? _stagingDir;
  Directory? _thumbsDir;

  Future<Directory> stagingDir() async {
    final cached = _stagingDir;
    if (cached != null) return cached;
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, AppConstants.stagingDirName));
    await dir.create(recursive: true);
    return _stagingDir = dir;
  }

  Future<Directory> _thumbs() async {
    final cached = _thumbsDir;
    if (cached != null) return cached;
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, AppConstants.thumbsDirName));
    await dir.create(recursive: true);
    return _thumbsDir = dir;
  }

  /// Returns a path inside the staging folder that does not exist yet.
  Future<File> reservePath(String originalName) async {
    final dir = await stagingDir();
    final safe = sanitizeFileName(originalName);
    final stem = p.basenameWithoutExtension(safe);
    final ext = p.extension(safe);
    var candidate = File(p.join(dir.path, safe));
    var counter = 1;
    while (await candidate.exists()) {
      candidate = File(p.join(dir.path, '${stem}_$counter$ext'));
      counter++;
    }
    return candidate;
  }

  /// Cheap pre-check so we do not download a file we already have.
  Future<bool> isAlreadyStaged({
    required String fileName,
    required int size,
    required DateTime dateTaken,
  }) {
    return _repository.existsByDedupKey(
      buildDedupKey(fileName, size, dateTaken),
    );
  }

  Future<String> saveThumbnail(Uint8List bytes, String fileName) async {
    final dir = await _thumbs();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final file = File(p.join(dir.path, '${stamp}_${sanitizeFileName(fileName)}.jpg'));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// Saves the record as `STAGED`. Returns null (and deletes the files) when
  /// an identical photo was already staged or uploaded.
  Future<PhotoRecord?> registerFile({
    required File file,
    required String originalName,
    required int reportedSize,
    required DateTime dateTaken,
    required PhotoSource source,
    String? thumbnailPath,
    int? albumId,
  }) async {
    final actualSize = await file.length();
    final record = PhotoRecord(
      fileName: originalName,
      localPath: file.path,
      thumbnailPath: thumbnailPath,
      fileSize: actualSize,
      dateTaken: dateTaken,
      source: source,
      dedupKey: buildDedupKey(originalName, reportedSize, dateTaken),
      createdAt: DateTime.now(),
      albumId: albumId,
    );
    final saved = await _repository.insertIfNew(record);
    if (saved == null) {
      await _deleteQuietly(file.path);
      if (thumbnailPath != null) await _deleteQuietly(thumbnailPath);
    }
    return saved;
  }

  Future<void> deleteFilesOf(PhotoRecord record) async {
    if (record.localPath.isNotEmpty) await _deleteQuietly(record.localPath);
    final thumb = record.thumbnailPath;
    if (thumb != null) await _deleteQuietly(thumb);
  }

  /// Removes half-written `.tmp` files left behind by a crash.
  Future<void> cleanOrphanTemps() async {
    final dir = await stagingDir();
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.tmp')) {
        await _deleteQuietly(entity.path);
      }
    }
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Best effort.
    }
  }
}
