import 'dart:async';
import 'dart:typed_data';

import '../../../core/utils/file_types.dart';
import '../../../data/models/remote_camera_file.dart';
import '../camera_connection.dart';
import 'ptp_constants.dart';
import 'ptp_dataset.dart';
import 'ptp_transport.dart';

class _PtpTask<T> {
  _PtpTask(this.action, this.completer);
  final Future<T> Function() action;
  final Completer<T> completer;
}

/// High-level PTP operations on top of any [PtpTransport].
///
/// PTP allows only one transaction at a time. High-priority calls (such as
/// checking for new camera shots and fetching newly captured thumbnails) run
/// ahead of low-priority tasks (such as background thumbnails for scrolling).
class PtpCamera implements CameraConnection {
  PtpCamera(this._transport, {required this.label});

  final PtpTransport _transport;

  @override
  final String label;

  final List<_PtpTask<dynamic>> _highQueue = [];
  final List<_PtpTask<dynamic>> _lowQueue = [];
  bool _running = false;

  Future<T> _locked<T>(
    Future<T> Function() action, {
    bool priority = true,
  }) {
    final completer = Completer<T>();
    final task = _PtpTask<T>(action, completer);
    if (priority) {
      _highQueue.add(task);
    } else {
      _lowQueue.add(task);
    }
    _processNextTask();
    return completer.future;
  }

  void _processNextTask() {
    if (_running) return;

    _PtpTask<dynamic>? task;
    if (_highQueue.isNotEmpty) {
      task = _highQueue.removeAt(0);
    } else if (_lowQueue.isNotEmpty) {
      task = _lowQueue.removeAt(0);
    }

    if (task == null) return;

    _running = true;
    task.action().then((result) {
      task!.completer.complete(result);
    }, onError: (error, stack) {
      task!.completer.completeError(error, stack);
    }).whenComplete(() {
      _running = false;
      _processNextTask();
    });
  }

  Future<PtpResult> _transact(
    int op,
    List<int> params, {
    String? saveToPath,
    Uint8List? payload,
    TransferProgress? onProgress,
    bool priority = true,
  }) {
    return _locked(
      () => _transport.transact(
        op,
        params,
        saveToPath: saveToPath,
        payload: payload,
        onProgress: onProgress,
      ),
      priority: priority,
    );
  }

  /// One raw command through the same queue, for brand-specific drivers.
  Future<PtpResult> command(
    int op,
    List<int> params, {
    String? saveToPath,
    Uint8List? payload,
  }) =>
      _transact(op, params, saveToPath: saveToPath, payload: payload);

  Future<Uint8List> _dataOf(
    int op,
    List<int> params,
    String what, {
    bool priority = true,
  }) async {
    final result = await _transact(op, params, priority: priority);
    final data = result.data;
    if (!result.ok || data == null) {
      throw PtpException(result.responseCode, what);
    }
    return data;
  }

  Future<void> openSession() async {
    final result = await _transact(PtpOp.openSession, [1]);
    if (!result.ok && result.responseCode != PtpResponse.sessionAlreadyOpen) {
      throw PtpException(result.responseCode, 'OpenSession');
    }
  }

  @override
  Future<Set<String>> getHandleSet() async {
    List<int> handles;
    try {
      handles = parseObjectHandles(
        await _dataOf(PtpOp.getObjectHandles, [0xFFFFFFFF, 0, 0], 'Get handles'),
      );
    } on PtpException {
      try {
        handles = parseObjectHandles(
          await _dataOf(
            PtpOp.getObjectHandles,
            [0xFFFFFFFF, 0, 0xFFFFFFFF],
            'Get handles',
          ),
        );
      } on PtpException {
        return const {};
      }
    }
    return handles.map((h) => '$h').toSet();
  }

  @override
  Future<List<RemoteCameraFile>> listFiles({
    void Function(int done, int total, List<RemoteCameraFile> currentFiles)? onProgress,
  }) async {
    List<int> handles;
    try {
      // storage = all, format = all, parent 0 = every object on the card
      handles = parseObjectHandles(
        await _dataOf(PtpOp.getObjectHandles, [0xFFFFFFFF, 0, 0], 'List files'),
      );
    } on PtpException {
      // Some cameras only accept "root folder" (0xFFFFFFFF).
      handles = parseObjectHandles(
        await _dataOf(
          PtpOp.getObjectHandles,
          [0xFFFFFFFF, 0, 0xFFFFFFFF],
          'List files',
        ),
      );
    }

    final files = <RemoteCameraFile>[];
    for (var i = handles.length - 1; i >= 0; i--) {
      try {
        final info = parseObjectInfo(
          await _dataOf(PtpOp.getObjectInfo, [handles[i]], 'GetObjectInfo'),
        );
        if (info.format != PtpFormat.association && isCameraImage(info.name)) {
          files.add(
            RemoteCameraFile(
              id: '${handles[i]}',
              name: info.name,
              size: info.size,
              dateTaken: info.dateTaken,
            ),
          );
        }
      } on PtpException {
        // Skip objects the camera refuses to describe.
      }
      onProgress?.call(handles.length - i, handles.length, List.unmodifiable(files));
    }

    files.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
    return files;
  }

  @override
  Future<List<RemoteCameraFile>> checkNewFiles(Set<String> knownIds) async {
    List<int> handles;
    try {
      handles = parseObjectHandles(
        await _dataOf(PtpOp.getObjectHandles, [0xFFFFFFFF, 0, 0], 'List handles'),
      );
    } on PtpException {
      try {
        handles = parseObjectHandles(
          await _dataOf(
            PtpOp.getObjectHandles,
            [0xFFFFFFFF, 0, 0xFFFFFFFF],
            'List handles',
          ),
        );
      } on PtpException {
        return const [];
      }
    }

    final newHandles = handles.where((h) => !knownIds.contains('$h')).toList();
    if (newHandles.isEmpty) return const [];

    final files = <RemoteCameraFile>[];
    for (var i = 0; i < newHandles.length; i++) {
      try {
        final info = parseObjectInfo(
          await _dataOf(PtpOp.getObjectInfo, [newHandles[i]], 'GetObjectInfo'),
        );
        if (info.format != PtpFormat.association && isCameraImage(info.name)) {
          files.add(
            RemoteCameraFile(
              id: '${newHandles[i]}',
              name: info.name,
              size: info.size,
              dateTaken: info.dateTaken,
            ),
          );
        }
      } on PtpException {
        // Skip objects the camera refuses to describe or is currently writing.
      }
    }

    files.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
    return files;
  }

  @override
  Future<Uint8List?> getThumbnail(
    RemoteCameraFile file, {
    bool highPriority = false,
  }) async {
    final handle = int.tryParse(file.id);
    if (handle == null) return null;

    // 1. Try PTP Op GetThumb (0x100A) with retry if camera is busy/writing
    const maxRetries = 3;
    for (var attempt = 0; attempt < maxRetries; attempt++) {
      try {
        final bytes = await _dataOf(
          PtpOp.getThumb,
          [handle],
          'GetThumb',
          priority: highPriority,
        );
        if (bytes.isNotEmpty) {
          final extracted = extractEmbeddedJpeg(bytes);
          return extracted ?? bytes;
        }
      } on PtpException catch (e) {
        if (e.responseCode == PtpResponse.deviceBusy ||
            e.responseCode == PtpResponse.noThumbnailPresent) {
          if (attempt < maxRetries - 1) {
            await Future<void>.delayed(
              Duration(milliseconds: 300 * (attempt + 1)),
            );
            continue;
          }
        }
        break;
      } catch (_) {
        break;
      }
    }

    // 2. Fallback: Try GetPartialObject (0x101B) for the first 128 KB header
    try {
      final headerBytes = await _dataOf(
        PtpOp.getPartialObject,
        [handle, 0, 131072],
        'GetPartialObject',
        priority: highPriority,
      );
      if (headerBytes.isNotEmpty) {
        final extracted = extractEmbeddedJpeg(headerBytes);
        if (extracted != null && extracted.isNotEmpty) {
          return extracted;
        }
      }
    } catch (_) {
      // Fallback failed
    }

    return null;
  }

  @override
  Future<void> downloadTo(
    RemoteCameraFile file,
    String destPath, {
    void Function(int received, int total)? onProgress,
  }) async {
    final result = await _transact(
      PtpOp.getObject,
      [int.parse(file.id)],
      saveToPath: destPath,
      onProgress: onProgress,
    );
    if (!result.ok) throw PtpException(result.responseCode, 'GetObject');
  }

  @override
  Future<void> close() async {
    try {
      await _transact(PtpOp.closeSession, [])
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      // The camera may already be gone.
    }
    await _transport.close();
  }
}
