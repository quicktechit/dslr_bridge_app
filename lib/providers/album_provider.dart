import 'package:flutter/foundation.dart';

import '../data/models/album_record.dart';
import '../data/models/photo_record.dart';
import '../data/repositories/album_repository.dart';
import '../data/repositories/photo_repository.dart';

class AlbumProvider extends ChangeNotifier {
  AlbumProvider(this._albumRepo, this._photoRepo);

  final AlbumRepository _albumRepo;
  final PhotoRepository _photoRepo;

  List<AlbumRecord> _albums = const [];
  bool _isLoading = false;
  bool _disposed = false;

  List<AlbumRecord> get albums => _albums;
  bool get isLoading => _isLoading;

  Future<void> loadAlbums() async {
    _isLoading = true;
    _notify();
    _albums = await _albumRepo.getAlbums();
    _isLoading = false;
    _notify();
  }

  Future<AlbumRecord> createAlbum({
    required String name,
    required DateTime date,
    required String description,
    required String label,
  }) async {
    final album = AlbumRecord(
      name: name,
      date: date,
      description: description,
      label: label,
      createdAt: DateTime.now(),
    );
    final created = await _albumRepo.createAlbum(album);
    await loadAlbums();
    return created;
  }

  Future<void> updateAlbum(AlbumRecord album) async {
    await _albumRepo.updateAlbum(album);
    await loadAlbums();
  }

  Future<void> deleteAlbum(int id) async {
    await _albumRepo.deleteAlbum(id);
    await loadAlbums();
  }

  Future<List<PhotoRecord>> getPhotosForAlbum(int albumId) async {
    return _photoRepo.photosForAlbum(albumId);
  }

  Future<void> assignPhotosToAlbum(List<int> photoIds, int albumId) async {
    await _photoRepo.assignAlbum(photoIds, albumId);
    await loadAlbums();
  }

  Future<void> removePhotosFromAlbum(List<int> photoIds) async {
    await _photoRepo.removeFromAlbum(photoIds);
    await loadAlbums();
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
