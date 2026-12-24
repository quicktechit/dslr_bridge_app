import 'package:flutter/foundation.dart';

import '../data/models/photo_record.dart';
import '../data/repositories/photo_repository.dart';
import '../services/staging_service.dart';

/// The unified review grid: every photo from USB, Wi-Fi and FTP ends up here.
class PhotoLibraryProvider extends ChangeNotifier {
  PhotoLibraryProvider(this._repository, this._staging);

  final PhotoRepository _repository;
  final StagingService _staging;

  List<PhotoRecord> _photos = const [];
  final Set<int> _selected = {};
  PhotoSource? _filter;
  bool _disposed = false;

  List<PhotoRecord> get photos => _photos;

  PhotoSource? get filter => _filter;

  List<PhotoRecord> get visible => _filter == null
      ? _photos
      : _photos.where((p) => p.source == _filter).toList();

  bool isSelected(int id) => _selected.contains(id);

  int get selectedCount => _selected.length;

  List<PhotoRecord> get selectedUploadable => _photos
      .where((p) => _selected.contains(p.id) && p.isUploadable)
      .toList();

  int countWhere(PhotoStatus status) =>
      _photos.where((p) => p.status == status).length;

  /// Photos that still need to be uploaded (staged or failed).
  int get pendingCount => _photos.where((p) => p.isUploadable).length;

  int get failedCount => countWhere(PhotoStatus.failed);

  int get uploadedCount => countWhere(PhotoStatus.uploaded);

  List<PhotoRecord> get failed =>
      _photos.where((p) => p.status == PhotoStatus.failed).toList();

  /// Called once at start-up.
  Future<void> load() async {
    await _repository.recoverInterrupted();
    await _staging.cleanOrphanTemps();
    await refresh();
  }

  Future<void> refresh() async {
    _photos = await _repository.visiblePhotos();
    final existing = _photos.map((p) => p.id).toSet();
    _selected.removeWhere((id) => !existing.contains(id));
    _notify();
  }

  void setFilter(PhotoSource? source) {
    _filter = source;
    _notify();
  }

  void toggleSelected(int id) {
    if (!_selected.remove(id)) _selected.add(id);
    _notify();
  }

  void selectAllVisible() {
    final candidates = visible.where((p) => p.isUploadable).map((p) => p.id!);
    final allSelected = candidates.every(_selected.contains);
    if (allSelected) {
      _selected.removeAll(candidates);
    } else {
      _selected.addAll(candidates);
    }
    _notify();
  }

  void deselect(Iterable<int> ids) {
    _selected.removeAll(ids);
    _notify();
  }

  void clearSelection() {
    _selected.clear();
    _notify();
  }

  /// Deletes blurry shots etc. Photos that were already uploaded keep their
  /// DB row (so they are not re-imported) but lose their local files.
  Future<void> deleteSelected() async {
    final targets = _photos
        .where((p) =>
            _selected.contains(p.id) &&
            p.status != PhotoStatus.queued &&
            p.status != PhotoStatus.uploading)
        .toList();
    for (final photo in targets) {
      await _staging.deleteFilesOf(photo);
    }
    await _repository.deleteByIds(
      targets.where((p) => p.status != PhotoStatus.uploaded).map((p) => p.id!).toList(),
    );
    await _repository.markLocalCleared(
      targets.where((p) => p.status == PhotoStatus.uploaded).map((p) => p.id!).toList(),
    );
    _selected.clear();
    await refresh();
  }

  /// "Cleanup (optional)": frees phone storage once photos are UPLOADED.
  /// Returns how many photos were cleared.
  Future<int> clearUploadedFromDevice() async {
    final uploaded =
        _photos.where((p) => p.status == PhotoStatus.uploaded).toList();
    for (final photo in uploaded) {
      await _staging.deleteFilesOf(photo);
    }
    await _repository.markLocalCleared(uploaded.map((p) => p.id!).toList());
    await refresh();
    return uploaded.length;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
