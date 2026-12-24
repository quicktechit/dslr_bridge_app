import 'package:flutter/foundation.dart';

import '../data/models/album_record.dart';
import '../data/models/create_album_request.dart';
import '../data/models/photo_record.dart';
import '../data/models/public_album.dart';
import '../services/album_service.dart';
import 'settings_provider.dart';

class AlbumProvider extends ChangeNotifier {
  AlbumProvider({
    AlbumService? albumService,
    SettingsProvider? settings,
  })  : _albumService = albumService ?? AlbumService(),
        _settings = settings;

  final AlbumService _albumService;
  final SettingsProvider? _settings;

  List<AlbumRecord> _albums = const [];
  List<PublicAlbum> _publicAlbums = const [];
  List<PhotoRecord> _activeAlbumPhotos = const [];
  bool _isLoading = false;
  bool _isRemoteLoading = false;
  bool _isAlbumPhotosLoading = false;
  String? _remoteError;
  bool _disposed = false;

  AlbumService get albumService => _albumService;

  List<AlbumRecord> get albums => _albums;
  List<PublicAlbum> get publicAlbums => _publicAlbums;
  List<PhotoRecord> get activeAlbumPhotos => _activeAlbumPhotos;
  bool get isLoading => _isLoading;
  bool get isRemoteLoading => _isRemoteLoading;
  bool get isAlbumPhotosLoading => _isAlbumPhotosLoading;
  String? get remoteError => _remoteError;

  /// Loads public albums directly from API `/api/v1/public/albums/`
  Future<void> loadAlbums({String? baseUrl}) async {
    await fetchPublicAlbums(baseUrl: baseUrl);
  }

  /// Fetches public albums from backend API endpoint `/api/v1/public/albums/`
  Future<List<PublicAlbum>> fetchPublicAlbums({String? baseUrl}) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : _settings?.baseUrl;

    _isLoading = true;
    _isRemoteLoading = true;
    _remoteError = null;
    _notify();

    try {
      final result = await _albumService.fetchPublicAlbums(baseUrl: effectiveBase);
      _publicAlbums = result.albums;
      _albums = result.albums.map((pa) => pa.toAlbumRecord()).toList();
      _isLoading = false;
      _isRemoteLoading = false;
      _notify();
      return _publicAlbums;
    } catch (e) {
      debugPrint('[AlbumProvider] Failed to fetch public albums from API: $e');
      _remoteError = e.toString();
      _isLoading = false;
      _isRemoteLoading = false;
      _notify();
      return _publicAlbums;
    }
  }

  /// Creates or fetches an album via POST `/api/v1/public/albums/get-or-create/`
  Future<PublicAlbum?> createOrGetAlbum(
    CreateAlbumRequest request, {
    String? baseUrl,
  }) async {
    _isLoading = true;
    _notify();

    try {
      final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
          ? baseUrl.trim()
          : _settings?.baseUrl;
      final token = _settings?.token;

      final created = await _albumService.createOrGetAlbum(
        request,
        baseUrl: effectiveBase,
        token: token,
      );

      await fetchPublicAlbums(baseUrl: effectiveBase);
      _isLoading = false;
      _notify();
      return created;
    } catch (e) {
      debugPrint('[AlbumProvider] Error in createOrGetAlbum: $e');
      _isLoading = false;
      _notify();
      rethrow;
    }
  }

  /// Loads photos for a specific album directly from API `/studio/events/{slug}/photos/`
  Future<void> loadPhotosForAlbum(AlbumRecord album) async {
    _isAlbumPhotosLoading = true;
    _notify();

    final albumSlug = (album.slug ?? album.code ?? album.name).trim();
    if (albumSlug.isEmpty) {
      _activeAlbumPhotos = const [];
      _isAlbumPhotosLoading = false;
      _notify();
      return;
    }

    try {
      final effectiveBase = _settings?.baseUrl;
      final token = _settings?.token;

      final result = await _albumService.fetchAlbumPhotos(
        baseUrl: effectiveBase,
        slug: albumSlug,
        token: token,
      );

      _activeAlbumPhotos = result.photos.map((p) => p.toPhotoRecord()).toList();
      _isAlbumPhotosLoading = false;
      _notify();
    } catch (e) {
      debugPrint('[AlbumProvider] Error fetching album photos from API: $e');
      _isAlbumPhotosLoading = false;
      _notify();
    }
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
