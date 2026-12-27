import 'package:flutter/foundation.dart';

import '../data/models/album_record.dart';
import '../data/models/create_album_request.dart';
import '../data/models/event_qr_link.dart';
import '../data/models/photo_record.dart';
import '../data/models/public_album.dart';
import '../data/repositories/album_repository.dart';
import 'settings_provider.dart';

class AlbumProvider extends ChangeNotifier {
  AlbumProvider({
    AlbumRepository? albumRepository,
    AlbumRepository? albumService,
    SettingsProvider? settings,
  })  : _albumRepository = albumRepository ?? albumService ?? AlbumRepository(),
        _settings = settings;

  final AlbumRepository _albumRepository;
  final SettingsProvider? _settings;

  List<AlbumRecord> _albums = const [];
  List<PublicAlbum> _publicAlbums = const [];
  List<PhotoRecord> _activeAlbumPhotos = const [];
  bool _isLoading = false;
  bool _isRemoteLoading = false;
  bool _isAlbumPhotosLoading = false;
  String? _remoteError;
  bool _disposed = false;

  int _currentPage = 1;
  int _totalCount = 0;
  bool _hasNextPage = false;
  bool _hasPreviousPage = false;
  String? _nextPageUrl;
  String? _previousPageUrl;

  AlbumRepository get albumRepository => _albumRepository;
  AlbumRepository get albumService => _albumRepository;

  List<AlbumRecord> get albums => _albums;
  List<PublicAlbum> get publicAlbums => _publicAlbums;
  List<PhotoRecord> get activeAlbumPhotos => _activeAlbumPhotos;
  bool get isLoading => _isLoading;
  bool get isRemoteLoading => _isRemoteLoading;
  bool get isAlbumPhotosLoading => _isAlbumPhotosLoading;
  String? get remoteError => _remoteError;

  int get currentPage => _currentPage;
  int get totalCount => _totalCount;
  bool get hasNextPage => _hasNextPage;
  bool get hasPreviousPage => _hasPreviousPage;
  String? get nextPageUrl => _nextPageUrl;
  String? get previousPageUrl => _previousPageUrl;

  /// Loads public albums directly from API `/api/v1/public/albums/my-albums/`
  Future<void> loadAlbums({String? baseUrl, int page = 1}) async {
    await fetchPublicAlbums(baseUrl: baseUrl, page: page);
  }

  /// Fetches public albums from backend API endpoint `/api/v1/public/albums/my-albums/`
  Future<List<PublicAlbum>> fetchPublicAlbums({
    String? baseUrl,
    int page = 1,
    bool append = false,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : _settings?.baseUrl;

    _isLoading = true;
    _isRemoteLoading = true;
    _remoteError = null;
    _notify();

    try {
      final result = await _albumRepository.fetchPublicAlbums(
        baseUrl: effectiveBase,
        page: page,
      );

      _currentPage = page;
      _totalCount = result.count;
      _hasNextPage = result.hasNext;
      _hasPreviousPage = result.hasPrevious;
      _nextPageUrl = result.next;
      _previousPageUrl = result.previous;

      if (append) {
        _publicAlbums = [..._publicAlbums, ...result.albums];
      } else {
        _publicAlbums = result.albums;
      }

      _albums = _publicAlbums.map((pa) => pa.toAlbumRecord()).toList();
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

  /// Loads the next page of public albums if available
  Future<List<PublicAlbum>> loadNextPage({String? baseUrl}) async {
    if (!_hasNextPage || _isLoading) return _publicAlbums;
    return fetchPublicAlbums(
      baseUrl: baseUrl,
      page: _currentPage + 1,
      append: true,
    );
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

      final created = await _albumRepository.createOrGetAlbum(
        request,
        baseUrl: effectiveBase,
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

      final result = await _albumRepository.fetchAlbumPhotos(
        baseUrl: effectiveBase,
        slug: albumSlug,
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

  /// Fetches QR links list for a specific event/album
  Future<List<EventQrLink>> fetchEventQrLinks(String eventId) async {
    return await _albumRepository.fetchEventQrLinks(eventId);
  }

  /// Creates a new QR link for an event/album
  Future<EventQrLink> createEventQrLink({
    required String eventId,
    int expiresInMinutes = 1440,
  }) async {
    return await _albumRepository.createEventQrLink(
      eventId: eventId,
      expiresInMinutes: expiresInMinutes,
    );
  }

  /// Revokes an event QR link by ID
  Future<void> revokeEventQrLink({
    required String eventId,
    required int linkId,
  }) async {
    await _albumRepository.revokeEventQrLink(
      eventId: eventId,
      linkId: linkId,
    );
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
