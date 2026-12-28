import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/utils/file_types.dart';
import '../../../data/models/remote_camera_file.dart';
import '../camera_connection.dart';
import '../ptp/ptp_camera.dart';
import '../ptp/ptp_constants.dart';
import '../ptp/ptp_dataset.dart';
import '../ptp/ptp_transport.dart';
import 'camera_drivers.dart';
import 'usb_channel.dart';

/// A USB camera that reports new shots using its brand's method.
class UsbPtpCamera extends PtpCamera implements CameraEventSource {
  UsbPtpCamera(
    super.transport, {
    required super.label,
    required this.vendorId,
    required Stream<PtpEvent> events,
  }) : _usbEvents = events;

  /// Handle Sony uses for a shot held in the camera's memory.
  static const int _sonyBufferHandle = 0xFFFFC001;

  final int vendorId;
  final Stream<PtpEvent> _usbEvents;

  CameraDriver? _driver;
  StreamSubscription<PtpEvent>? _usbSub;
  StreamSubscription<int>? _handleSub;
  final _added = StreamController<int>.broadcast();

  final Set<int> _pending = {};
  final List<RemoteCameraFile> _ready = [];
  final Map<String, String> _localCopies = {};
  Future<void> _sonyQueue = Future<void>.value();
  int _sequence = 0;
  bool _closed = false;

  bool _appModeEnabled = true;
  bool get appModeEnabled => _appModeEnabled;

  @override
  Stream<int> get objectAdded => _added.stream;

  @override
  Future<void> openSession() async {
    await super.openSession();

    var driver = CameraDriver.forVendor(vendorId, command);
    try {
      await driver.start();
    } catch (_) {
      // Wrong USB mode or unsupported model: use the standard method.
      await driver.dispose();
      driver = StandardDriver(command);
    }
    _driver = driver;
    _handleSub = driver.objectAdded.listen(_onHandle);
    _usbSub = _usbEvents.listen((e) => driver.onEvent(e.code, e.params));

    // Request camera firmware to keep LCD review / screen playback enabled (Card + PC)
    await _configureCameraLcdPlayback();
  }

  Future<bool> setApplicationMode(bool enabled) async {
    if (vendorId == 0x04B0) {
      final ok = await setNikonApplicationMode(enabled);
      if (ok) _appModeEnabled = enabled;
      return _appModeEnabled;
    }
    return enabled;
  }

  Future<bool> setNikonApplicationMode(bool enabled) async {
    final value = enabled ? 1 : 0;
    try {
      // 1. Inspect GetDevicePropDesc (0x1014) to match the camera's exact dataType width.
      final descResp = await command(0x1014, [0xD1F0]);
      Uint8List payload;
      if (descResp.ok && descResp.data != null && descResp.data!.length >= 5) {
        final data = descResp.data!;
        final bd = ByteData.sublistView(data);
        final dataType = bd.getUint16(2, Endian.little);
        if (dataType == 0x0003 || dataType == 0x0004) {
          payload = Uint8List(2)..buffer.asByteData().setUint16(0, value, Endian.little);
        } else if (dataType == 0x0005 || dataType == 0x0006) {
          payload = Uint8List(4)..buffer.asByteData().setUint32(0, value, Endian.little);
        } else {
          payload = Uint8List.fromList([value]);
        }
      } else {
        payload = Uint8List.fromList([value]);
      }

      // 2. Set property value (0x1016)
      final resp = await command(0x1016, [0xD1F0], payload: payload);
      return resp.ok;
    } catch (_) {
      return false;
    }
  }

  Future<void> _configureCameraLcdPlayback() async {
    try {
      if (vendorId == 0x04A9) {
        // Canon EOS SaveTarget: 1 = Card, 2 = PC, 3 = Card + PC
        await command(0x9110, [0xD10B, 3]);
      } else if (vendorId == 0x054C) {
        // Sony PC Remote Save Destination: 2 = Card, 3 = PC + Card
        await command(0x9202, [0xD215, 3]);
      } else if (vendorId == 0x04B0) {
        // Nikon: 0x90C2 (ChangeCameraMode) -> 0 = Camera mode (physical controls active)
        await command(0x90C2, [0]);
        // Set RecordingMedia to Card (0xD10B = 0)
        try {
          await command(0x1016, [0xD10B], payload: Uint8List.fromList([0]));
        } catch (_) {}
        // Set ApplicationMode 0xD1F0 = 1 (Keeps camera LCD screen review & playback active!)
        final success = await setNikonApplicationMode(true);
        _appModeEnabled = success;
      }
    } catch (_) {
      // Camera may not allow property set or may already be set in hardware menu.
    }
  }

  void _onHandle(int handle) {
    if (handle == _sonyBufferHandle) {
      // Must be downloaded now, before the next shot replaces it.
      _sonyQueue = _sonyQueue.then((_) => _fetchSonyShot(handle));
    } else if (_pending.add(handle)) {
      if (!_added.isClosed) _added.add(handle);
    }
  }

  Future<void> _fetchSonyShot(int handle) async {
    if (_closed) return;
    try {
      final file = await _describe(handle);
      if (file == null) return;
      final id = 'sony-${DateTime.now().microsecondsSinceEpoch}-${_sequence++}';
      final path = '${Directory.systemTemp.path}/$id';
      final result = await command(PtpOp.getObject, [handle], saveToPath: path);
      if (!result.ok) return;
      _localCopies[id] = path;
      _ready.add(
        RemoteCameraFile(
          id: id,
          name: file.name,
          size: await File(path).length(),
          dateTaken: file.dateTaken ?? DateTime.now(),
        ),
      );
      if (!_added.isClosed) _added.add(handle);
    } catch (_) {
      // Transfer failed: the shot is still handled by the camera.
    }
  }

  /// Reads a new file's details, waiting while the camera finishes LCD screen playback.
  Future<RemoteCameraFile?> _describe(int handle) async {
    // Give the camera time to finish writing to card and render LCD review/playback first
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    for (var attempt = 0; attempt < 10; attempt++) {
      final result = await command(PtpOp.getObjectInfo, [handle]);
      final data = result.data;
      if (result.ok && data != null) {
        final info = parseObjectInfo(data);
        if (info.format == PtpFormat.association || !isCameraImage(info.name)) {
          return null;
        }
        return RemoteCameraFile(
          id: '$handle',
          name: info.name,
          size: info.size,
          dateTaken: info.dateTaken,
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    return null;
  }

  @override
  Future<List<RemoteCameraFile>> listFiles({
    void Function(int done, int total, List<RemoteCameraFile> currentFiles)? onProgress,
  }) async {
    try {
      return await super.listFiles(onProgress: onProgress);
    } on PtpException {
      // In PC Remote mode a Sony may not allow browsing the card.
      if (_driver is SonyDriver) return [];
      rethrow;
    }
  }

  @override
  Future<List<RemoteCameraFile>> checkNewFiles(Set<String> knownIds) async {
    final found = _ready.where((f) => !knownIds.contains(f.id)).toList();
    _ready.clear();

    for (final handle in _pending.toList()) {
      if (!knownIds.contains('$handle')) {
        final file = await _describe(handle);
        if (file != null) found.add(file);
      }
      _pending.remove(handle);
    }

    // Nikon and Sony report every shot via events, so never re-read the card for them.
    // StandardDriver falls back to card listing comparison if no interrupt events are received.
    if (found.isNotEmpty || _driver is NikonDriver || _driver is SonyDriver) {
      return found;
    }
    return super.checkNewFiles(knownIds); // backup: compare the card listing
  }

  @override
  Future<Uint8List?> getThumbnail(
    RemoteCameraFile file, {
    bool highPriority = false,
  }) async {
    final path = _localCopies[file.id];
    if (path == null) {
      return super.getThumbnail(file, highPriority: highPriority);
    }
    final reader = await File(path).open();
    try {
      return _exifPreview(await reader.read(256 * 1024));
    } finally {
      await reader.close();
    }
  }

  /// The small JPEG stored inside a photo's header, if there is one.
  Uint8List? _exifPreview(Uint8List bytes) {
    for (var i = 2; i + 2 < bytes.length; i++) {
      if (bytes[i] == 0xFF && bytes[i + 1] == 0xD8 && bytes[i + 2] == 0xFF) {
        for (var j = i + 2; j + 1 < bytes.length; j++) {
          if (bytes[j] == 0xFF && bytes[j + 1] == 0xD9) {
            return bytes.sublist(i, j + 2);
          }
        }
      }
    }
    return null;
  }

  @override
  Future<void> downloadTo(
    RemoteCameraFile file,
    String destPath, {
    void Function(int received, int total)? onProgress,
  }) async {
    final path = _localCopies[file.id];
    if (path == null) {
      return super.downloadTo(file, destPath, onProgress: onProgress);
    }
    await File(path).copy(destPath);
    onProgress?.call(file.size, file.size);
  }

  @override
  Future<void> close() async {
    _closed = true;
    await _usbSub?.cancel();
    await _handleSub?.cancel();
    await _driver?.dispose();
    for (final path in _localCopies.values) {
      try {
        await File(path).delete();
      } catch (_) {
        // Already removed.
      }
    }
    await _added.close();
    await super.close();
  }
}
