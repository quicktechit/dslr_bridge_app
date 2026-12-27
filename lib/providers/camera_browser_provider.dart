import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/utils/error_text.dart';
import '../data/models/album_record.dart';
import '../data/models/photo_record.dart';
import '../data/models/public_album.dart';
import '../data/models/remote_camera_file.dart';
import '../data/repositories/album_repository.dart';
import '../services/camera/camera_connection.dart';
import '../services/staging_service.dart';
import 'photo_library_provider.dart';
import 'settings_provider.dart';

enum CameraReadMode {
  /// Read all existing photos on the camera SD card + monitor for new shots.
  fullCard,

  /// Fast mode: ignore old photos on the SD card and only receive new live shots.
  liveOnly,
}

/// Shared "browse the camera card -> tick photos -> Import / Direct Server Upload" logic used
/// by the USB and Wi-Fi (PTP/IP) screens. Subclasses only know how to open a
/// [CameraConnection].
class CameraBrowserProvider extends ChangeNotifier {
  CameraBrowserProvider({
    required this.staging,
    required this.library,
    required this.source,
    AlbumRepository? albumRepository,
    AlbumRepository? albumService,
    SettingsProvider? settings,
  })  : _albumRepository = albumRepository ?? albumService,
        _settings = settings;

  final StagingService staging;
  final PhotoLibraryProvider library;
  final PhotoSource source;
  final AlbumRepository? _albumRepository;
  final SettingsProvider? _settings;

  CameraConnection? _connection;
  List<RemoteCameraFile> _files = const [];
  bool _fullCardReadComplete = false;
  final Set<String> _selected = {};
  final Map<String, Future<Uint8List?>> _thumbFutures = {};
  final Map<String, Uint8List> _thumbBytes = {};
  final Set<String> _newFileIds = {};
  final Set<String> _uploadedFileIds = {};
  final Set<String> _liveOnlyBaselineHandles = {};

  CameraReadMode _readMode = CameraReadMode.fullCard;
  Timer? _livePollTimer;
  StreamSubscription<int>? _eventSub;
  bool _eventPending = false;
  bool _draining = false;
  bool _polling = false;
  bool _autoImportLive = false;
  bool _releasePtpAfterCapture = false;

  String? _selectedSlug;
  PublicAlbum? _selectedAlbum;
  bool _isDirectUploadMode = true;

  bool _busy = false;
  String? _status;
  String? _error;
  int _listDone = 0;
  int _listTotal = 0;

  bool _importing = false;
  int _importDone = 0;
  int _importTotal = 0;
  double _fileProgress = 0;
  String? _currentFile;
  String? _lastSummary;

  bool _disposed = false;

  // ---- state for the UI ---------------------------------------------------

  bool get isConnected => _connection != null;
  String? get connectionLabel => _connection?.label;
  List<RemoteCameraFile> get files => _files;
  bool get busy => _busy;
  String? get status => _status;
  String? get error => _error;
  int get listDone => _listDone;
  int get listTotal => _listTotal;
  bool get importing => _importing;
  int get importDone => _importDone;
  int get importTotal => _importTotal;
  double get fileProgress => _fileProgress;
  String? get currentFile => _currentFile;
  String? get lastSummary => _lastSummary;
  int get selectedCount => _selected.length;

  CameraReadMode get readMode => _readMode;
  bool get autoImportLive => _autoImportLive;
  bool get releasePtpAfterCapture => _releasePtpAfterCapture;
  Set<String> get newFileIds => _newFileIds;
  Set<String> get uploadedFileIds => _uploadedFileIds;
  bool isUploaded(String id) => _uploadedFileIds.contains(id);
  bool get hasCompletedFullCardRead => _fullCardReadComplete;

  String? get selectedSlug => _selectedSlug ?? _selectedAlbum?.slug;
  PublicAlbum? get selectedAlbum => _selectedAlbum;
  bool get isDirectUploadMode => _isDirectUploadMode;

  void setDirectUploadMode(bool enable) {
    _isDirectUploadMode = enable;
    safeNotify();
  }

  void setSelectedSlug(String? slug, {bool notify = true}) {
    _selectedSlug = slug?.trim();
    if (notify) safeNotify();
  }

  void setSelectedAlbum(PublicAlbum? album, {bool notify = true}) {
    _selectedAlbum = album;
    if (album != null && album.slug.trim().isNotEmpty) {
      _selectedSlug = album.slug.trim();
    }
    if (notify) safeNotify();
  }

  void setSelectedAlbumRecord(AlbumRecord album, {bool notify = true}) {
    final effectiveSlug = (album.slug ?? album.code ?? album.name).trim();
    if (effectiveSlug.isNotEmpty) {
      _selectedSlug = effectiveSlug;
    }
    if (notify) safeNotify();
  }

  void setReleasePtpAfterCapture(bool enable) {
    _releasePtpAfterCapture = enable;
    safeNotify();
  }

  void setReadMode(CameraReadMode mode) {
    if (_readMode == mode) return;
    _readMode = mode;
    safeNotify();
    if (isConnected && !_busy && !_importing) {
      if (mode == CameraReadMode.fullCard) {
        loadFiles();
      } else {
        initializeLiveOnly();
      }
    }
  }

  void setAutoImportLive(bool enable) {
    _autoImportLive = enable;
    safeNotify();
  }

  bool isSelected(String id) => _selected.contains(id);

  /// Text appended to the import summary (PTP/IP reminds about internet).
  @protected
  String get postImportHint => '';

  /// Whether the camera session is closed once the import finished.
  @protected
  bool get disconnectAfterImport => false;

  // ---- selection ----------------------------------------------------------

  void toggle(String id) {
    if (!_selected.remove(id)) _selected.add(id);
    safeNotify();
  }

  void selectAll() {
    if (_selected.length == _files.length) {
      _selected.clear();
    } else {
      _selected.addAll(_files.map((f) => f.id));
    }
    safeNotify();
  }

  // ---- subclass hooks -----------------------------------------------------

  @protected
  void setBusy(String? status) {
    _busy = status != null;
    _status = status;
    if (status != null) {
      _error = null;
      _lastSummary = null;
    }
    safeNotify();
  }

  @protected
  void setError(Object error) {
    _busy = false;
    _status = null;
    _error = describeError(error);
    safeNotify();
  }

  /// Takes ownership of an open connection and loads its file list.
  @protected
  Future<void> attach(CameraConnection connection) async {
    await _dropConnection();
    _connection = connection;
    try {
      await WakelockPlus.enable();
    } catch (_) {}
    if (_readMode == CameraReadMode.liveOnly) {
      await initializeLiveOnly();
    } else {
      if (!_fullCardReadComplete || _files.isEmpty) {
        await loadFiles();
      }
    }
    _startLivePolling();
  }

  Future<void> initializeLiveOnly() async {
    final connection = _connection;
    if (connection == null) return;
    setBusy('Setting up Live Capture mode...');
    try {
      final handles = await connection.getHandleSet();
      _liveOnlyBaselineHandles.clear();
      _liveOnlyBaselineHandles.addAll(handles);
      _files = const [];
      _selected.clear();
      _newFileIds.clear();
      _busy = false;
      _status = null;
      safeNotify();
    } catch (e) {
      await _dropConnection();
      setError(e);
    }
  }

  Future<void> loadFiles({bool force = false}) async {
    final connection = _connection;
    if (connection == null) return;
    if (!force && _fullCardReadComplete && _files.isNotEmpty) return;
    setBusy('Reading camera card...');
    _listDone = 0;
    _listTotal = 0;
    try {
      _files = await connection.listFiles(
        onProgress: (done, total) {
          _listDone = done;
          _listTotal = total;
          safeNotify();
        },
      );
      _fullCardReadComplete = true;
      _selected.clear();
      _newFileIds.clear();
      _busy = false;
      _status = null;
      safeNotify();
    } catch (e) {
      await _dropConnection();
      setError(e);
    }
  }

  Future<Uint8List?> thumbnailFor(
      RemoteCameraFile file, {
        bool highPriority = false,
      }) {
    return _thumbFutures.putIfAbsent(file.id, () async {
      try {
        final bytes = await _connection?.getThumbnail(
          file,
          highPriority: highPriority,
        );
        if (bytes != null) _thumbBytes[file.id] = bytes;
        return bytes;
      } catch (_) {
        return null;
      }
    });
  }

  // ---- live detection without full reload ---------------------------------

  void _startLivePolling() {
    _stopLivePolling();
    final Object? connection = _connection;
    if (connection == null) return;
    var interval = const Duration(seconds: 3);
    if (connection is CameraEventSource) {
      _eventSub = connection.objectAdded.listen((_) => _onCameraEvent());
      interval = const Duration(seconds: 15); // backup only
    }
    _livePollTimer = Timer.periodic(interval, (_) => _checkForNewFiles());
  }

  /// Runs a check for a camera event, waiting if the camera is in use.
  Future<void> _onCameraEvent() async {
    _eventPending = true;
    if (_draining) return;
    _draining = true;
    while (_eventPending && !_disposed && _connection != null) {
      if (_busy || _importing || _polling) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        continue;
      }
      _eventPending = false;
      // Allow the camera 2 seconds to display LCD playback/review before reading PTP object details
      await Future<void>.delayed(const Duration(milliseconds: 2000));
      await _checkForNewFiles();
    }
    _draining = false;
  }

  void _stopLivePolling() {
    _livePollTimer?.cancel();
    _livePollTimer = null;
    _eventSub?.cancel();
    _eventSub = null;
  }

  Future<void> _checkForNewFiles() async {
    final connection = _connection;
    if (connection == null || _busy || _importing || _polling || _disposed) {
      return;
    }
    _polling = true;
    try {
      final knownIds = _files.map((f) => f.id).toSet()..addAll(_liveOnlyBaselineHandles);
      final newFiles = await connection.checkNewFiles(knownIds);
      if (newFiles.isNotEmpty && !_disposed && _connection == connection) {
        final updatedFiles = List<RemoteCameraFile>.from(_files);
        for (final file in newFiles) {
          if (!updatedFiles.any((f) => f.id == file.id)) {
            updatedFiles.add(file);
            _newFileIds.add(file.id);
          }
        }
        updatedFiles.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
        _files = updatedFiles;

        // Fetch thumbnails with a slight delay so as not to interrupt camera LCD playback review
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!_disposed) {
            for (final file in newFiles) {
              thumbnailFor(file, highPriority: true);
            }
          }
        });

        _lastSummary = 'New photo captured on camera (${newFiles.first.name})!';
        safeNotify();

        if (_autoImportLive && !_importing) {
          if (_isDirectUploadMode) {
            await _uploadFileListDirectlyToServer(newFiles, isLiveAutoImport: true);
          } else {
            await _importFileList(newFiles, isLiveAutoImport: true);
          }
        }

        if (_releasePtpAfterCapture) {
          _lastSummary = 'Photo received (${newFiles.first.name})! PTP session released so you can use camera LCD playback.';
          await Future<void>.delayed(const Duration(milliseconds: 400));
          await _dropConnection();
        }
      }
    } catch (_) {
      // Quiet poll error handling.
    } finally {
      _polling = false;
    }
  }

  // ---- import & direct server upload -------------------------------------

  /// "Import to App" or "Upload to Server": handles downloading from camera and
  /// uploading directly to server or saving locally based on [isDirectUploadMode].
  Future<void> importSelected({String? targetSlug}) async {
    final targets = _files.where((f) => _selected.contains(f.id)).toList();
    if (targets.isEmpty) return;

    if (_isDirectUploadMode) {
      await uploadSelectedDirectlyToServer(targetSlug: targetSlug);
    } else {
      await _importFileList(targets);
    }
  }

  /// Uploads selected photos directly to the server API:
  /// POST `/api/v1/studio/events/<slug>/photos/upload/`
  Future<void> uploadSelectedDirectlyToServer({
    String? targetSlug,
    int sortOrder = 0,
    bool isCover = false,
  }) async {
    final targets = _files.where((f) => _selected.contains(f.id)).toList();
    await _uploadFileListDirectlyToServer(
      targets,
      targetSlug: targetSlug,
      sortOrder: sortOrder,
      isCover: isCover,
    );
  }

  Future<void> _uploadFileListDirectlyToServer(
    List<RemoteCameraFile> targets, {
    String? targetSlug,
    bool isLiveAutoImport = false,
    int sortOrder = 0,
    bool isCover = false,
  }) async {
    final slug = (targetSlug ?? selectedSlug ?? '').trim();

    if (slug.isEmpty) {
      setError('Please select or enter an Event Album slug first.');
      return;
    }

    final connection = _connection;
    if (connection == null || _importing || targets.isEmpty) return;

    _importing = true;
    _importDone = 0;
    _importTotal = targets.length;
    _lastSummary = null;
    _status = 'Uploading directly to server ($slug)...';
    var uploadedCount = 0;
    var failedCount = 0;
    safeNotify();

    final repository = _albumRepository ?? AlbumRepository();
    final baseUrl = _settings?.baseUrl;

    for (final file in targets) {
      _currentFile = file.name;
      _fileProgress = 0;
      safeNotify();

      File? tempFile;
      try {
        final tempDir = Directory.systemTemp;
        final tempPath = '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
        tempFile = File(tempPath);

        // 1. Download photo from USB camera to temp file (progress: 0.0 -> 0.4)
        await connection.downloadTo(
          file,
          tempPath,
          onProgress: (received, total) {
            final denominator = total > 0 ? total : file.size;
            _fileProgress = denominator > 0 ? (received / denominator) * 0.4 : 0;
            safeNotify();
          },
        );

        _fileProgress = 0.4;
        safeNotify();

        // 2. Upload temp file directly to server endpoint POST /api/v1/studio/events/<slug>/photos/upload/ (progress: 0.4 -> 1.0)
        await repository.uploadPhotosToEvent(
          slug: slug,
          files: [tempFile],
          baseUrl: baseUrl,
          sortOrder: sortOrder,
          isCover: isCover,
          onSendProgress: (sent, total) {
            if (total > 0) {
              _fileProgress = 0.4 + (sent / total) * 0.6;
              safeNotify();
            }
          },
        );

        _uploadedFileIds.add(file.id);
        uploadedCount++;
      } catch (e) {
        debugPrint('[CameraBrowserProvider] Direct upload failed for ${file.name}: $e');
        failedCount++;
      } finally {
        if (tempFile != null) {
          try {
            if (await tempFile.exists()) await tempFile.delete();
          } catch (_) {}
        }
      }
      _importDone++;
      safeNotify();
    }

    _importing = false;
    _currentFile = null;
    if (!isLiveAutoImport) {
      _selected.clear();
    }

    final parts = <String>[
      isLiveAutoImport
          ? 'Live uploaded $uploadedCount photo${uploadedCount == 1 ? '' : 's'} directly to server ($slug)'
          : 'Uploaded $uploadedCount photo${uploadedCount == 1 ? '' : 's'} directly to server ($slug)',
      if (failedCount > 0) '$failedCount failed',
    ];
    _lastSummary = '${parts.join(', ')}.$postImportHint';

    if (disconnectAfterImport) {
      await _dropConnection();
    }
    safeNotify();
  }

  Future<void> _importFileList(
      List<RemoteCameraFile> targets, {
        bool isLiveAutoImport = false,
      }) async {
    final connection = _connection;
    if (connection == null || _importing || targets.isEmpty) return;

    _importing = true;
    _importDone = 0;
    _importTotal = targets.length;
    _lastSummary = null;
    var imported = 0;
    var duplicates = 0;
    var failed = 0;
    safeNotify();

    for (final file in targets) {
      _currentFile = file.name;
      _fileProgress = 0;
      safeNotify();

      File? destination;
      try {
        final date = file.effectiveDate;
        if (await staging.isAlreadyStaged(
          fileName: file.name,
          size: file.size,
          dateTaken: date,
        )) {
          duplicates++;
        } else {
          destination = await staging.reservePath(file.name);
          await connection.downloadTo(
            file,
            destination.path,
            onProgress: (received, total) {
              final denominator = total > 0 ? total : file.size;
              _fileProgress = denominator > 0 ? received / denominator : 0;
              safeNotify();
            },
          );

          String? thumbPath;
          try {
            final bytes = _thumbBytes[file.id] ?? await connection.getThumbnail(file, highPriority: true);
            if (bytes != null) {
              thumbPath = await staging.saveThumbnail(bytes, file.name);
            }
          } catch (_) {
            // Previews are optional.
          }

          final record = await staging.registerFile(
            file: destination,
            originalName: file.name,
            reportedSize: file.size,
            dateTaken: date,
            source: source,
            thumbnailPath: thumbPath,
          );
          if (record == null) {
            duplicates++;
          } else {
            _uploadedFileIds.add(file.id);
            imported++;
          }
        }
      } catch (_) {
        failed++;
        if (destination != null) {
          try {
            if (await destination.exists()) await destination.delete();
          } catch (_) {
            // Ignore.
          }
        }
      }
      _importDone++;
      safeNotify();
    }

    await library.refresh();

    _importing = false;
    _currentFile = null;
    if (!isLiveAutoImport) {
      _selected.clear();
    }
    final parts = <String>[
      isLiveAutoImport
          ? 'Live auto-imported $imported photo${imported == 1 ? '' : 's'}'
          : 'Imported $imported photo${imported == 1 ? '' : 's'}',
      if (duplicates > 0) '$duplicates already on this phone',
      if (failed > 0) '$failed failed',
    ];
    _lastSummary = '${parts.join(', ')}.$postImportHint';

    if (disconnectAfterImport) {
      await _dropConnection();
    }
    safeNotify();
  }

  // ---- teardown -----------------------------------------------------------

  Future<void> disconnect({bool notify = true}) async {
    await _dropConnection();
    _lastSummary = null;
    _error = null;
    _busy = false;
    _status = null;
    if (notify) safeNotify();
  }

  Future<void> _dropConnection() async {
    _stopLivePolling();
    try {
      await WakelockPlus.disable();
    } catch (_) {}
    final connection = _connection;
    _connection = null;
    _files = const [];
    _fullCardReadComplete = false;
    _selected.clear();
    _thumbFutures.clear();
    _thumbBytes.clear();
    _newFileIds.clear();
    _liveOnlyBaselineHandles.clear();
    if (connection != null) {
      try {
        await connection.close();
      } catch (_) {
        // Camera may already be gone.
      }
    }
  }

  @protected
  void safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopLivePolling();
    try {
      WakelockPlus.disable();
    } catch (_) {}
    final connection = _connection;
    _connection = null;
    if (connection != null) {
      connection.close().catchError((Object _) {});
    }
    super.dispose();
  }
}