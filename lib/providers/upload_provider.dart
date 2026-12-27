import 'dart:collection';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../data/models/photo_record.dart';
import '../data/repositories/photo_repository.dart';
import '../services/connectivity_service.dart';
import '../data/repositories/upload_repository.dart';
import 'photo_library_provider.dart';
import 'settings_provider.dart';

/// Shared workflow: "Upload Selected" -> connectivity check -> queue ->
/// 2-3 parallel uploads -> per-file status -> retry failed.
class UploadProvider extends ChangeNotifier {
  UploadProvider({
    required this.library,
    required this.settings,
    required this.repository,
    required this.service,
    required this.connectivity,
  });

  final PhotoLibraryProvider library;
  final SettingsProvider settings;
  final PhotoRepository repository;
  final UploadRepository service;
  final ConnectivityService connectivity;

  final Map<int, double> _progress = {};
  List<int> _pendingIds = const [];
  CancelToken? _cancelToken;
  bool _busy = false;
  bool _offline = false;
  bool _disposed = false;
  String? _message;
  int _total = 0;
  int _done = 0;
  int _failed = 0;

  bool get isUploading => _busy;

  /// True when the last attempt was blocked by missing internet (e.g. phone
  /// still joined to the camera hotspot). The UI shows a Retry banner.
  bool get offline => _offline;

  String? get message => _message;

  int get total => _total;
  int get finished => _done + _failed;

  double get overallProgress => _total == 0 ? 0 : finished / _total;

  double? progressFor(int id) => _progress[id];

  Future<void> uploadSelected() =>
      _start(library.selectedUploadable.map((p) => p.id!).toList());

  Future<void> retryFailed() =>
      _start(library.failed.map((p) => p.id!).toList());

  Future<void> retryAfterOffline() => _start(_pendingIds);

  void cancel() => _cancelToken?.cancel('Cancelled by user');

  Future<void> _start(List<int> ids) async {
    if (_busy) return;

    final wanted = ids.toSet();
    final items = library.photos
        .where((p) => wanted.contains(p.id) && p.isUploadable)
        .toList();

    if (items.isEmpty) {
      _message = 'Nothing to upload. Select some photos first.';
      _notify();
      return;
    }
    if (!settings.isConfigured) {
      _message = 'Set your backend URL in Settings first.';
      _notify();
      return;
    }

    _pendingIds = items.map((p) => p.id!).toList();
    _busy = true;
    _offline = false;
    _message = 'Checking connection...';
    _notify();

    final online = await connectivity.hasInternet(host: settings.apiHost);
    if (!online) {
      _busy = false;
      _offline = true;
      _message = null;
      _notify();
      return;
    }

    _total = items.length;
    _done = 0;
    _failed = 0;
    _message = null;
    _cancelToken = CancelToken();

    // STAGED/FAILED -> QUEUED
    await repository.updateStatus(_pendingIds, PhotoStatus.queued);
    await library.refresh();

    final queue = Queue<PhotoRecord>.of(items);
    Future<void> worker() async {
      while (queue.isNotEmpty && !(_cancelToken?.isCancelled ?? false)) {
        await _uploadOne(queue.removeFirst());
      }
    }

    try {
      await Future.wait([
        for (var i = 0; i < min(AppConstants.maxParallelUploads, items.length); i++)
          worker(),
      ]);
    } finally {
      final cancelled = _cancelToken?.isCancelled ?? false;
      // Anything cancelled before it started goes back to STAGED.
      await repository.resetUnfinished(_pendingIds);
      _progress.clear();
      _busy = false;
      _message = cancelled
          ? 'Upload cancelled. $_done uploaded.'
          : _failed == 0
              ? 'Uploaded $_done of $_total photos.'
              : 'Uploaded $_done of $_total. $_failed failed: tap Retry Failed.';
      await library.refresh();
      _notify();
    }
  }

  Future<void> _uploadOne(PhotoRecord photo) async {
    final id = photo.id!;
    await repository.updateStatus([id], PhotoStatus.uploading);
    _progress[id] = 0;
    await library.refresh();

    try {
      await service.upload(
        photo,
        settings.uploadConfig,
        cancelToken: _cancelToken,
        onProgress: (value) {
          final last = _progress[id] ?? 0;
          if (value - last >= 0.02 || value >= 1) {
            _progress[id] = value;
            _notify();
          }
        },
      );
      await repository.updateStatus([id], PhotoStatus.uploaded);
      _done++;
      library.deselect([id]);
    } on UploadFailure catch (e) {
      if (e.cancelled) {
        await repository.updateStatus([id], PhotoStatus.staged);
      } else {
        await repository.updateStatus([id], PhotoStatus.failed, error: e.message);
        _failed++;
      }
    } catch (e) {
      await repository.updateStatus([id], PhotoStatus.failed, error: e.toString());
      _failed++;
    } finally {
      _progress.remove(id);
      await library.refresh();
      _notify();
    }
  }

  void dismissMessage() {
    _message = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelToken?.cancel('Disposed');
    super.dispose();
  }
}
