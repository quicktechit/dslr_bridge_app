import 'dart:async';
import 'dart:typed_data';

import '../ptp/ptp_transport.dart';

typedef PtpCommand = Future<PtpResult> Function(int opCode, List<int> params);

/// Brand-specific "a new photo was taken" detection.
abstract class CameraDriver {
  CameraDriver(this.command);

  final PtpCommand command;
  final _handles = StreamController<int>.broadcast();
  Timer? _timer;
  bool _polling = false;

  Stream<int> get objectAdded => _handles.stream;

  static CameraDriver forVendor(int vendorId, PtpCommand command) {
    switch (vendorId) {
      case 0x04A9: // Canon
        return CanonEosDriver(command);
      case 0x054C: // Sony
        return SonyDriver(command);
      case 0x04B0: // Nikon
        return NikonDriver(command);
      default:
        return StandardDriver(command);
    }
  }

  /// Called once, after OpenSession.
  Future<void> start() async {}

  /// Every event from the USB interrupt endpoint.
  void onEvent(int code, List<int> params) {
    if (code == 0x4002 && params.isNotEmpty) emit(params.first);
  }

  void emit(int handle) {
    if (!_handles.isClosed) _handles.add(handle);
  }

  /// For brands that must be asked for their events.
  void pollEvery(Duration interval, Future<void> Function() poll) {
    _timer = Timer.periodic(interval, (_) async {
      if (_polling) return;
      _polling = true;
      try {
        await poll();
      } catch (_) {
        // Camera busy or unplugged: try again on the next tick.
      } finally {
        _polling = false;
      }
    });
  }

  void stopPolling() => _timer?.cancel();

  Future<void> dispose() async {
    stopPolling();
    await _handles.close();
  }
}

/// Cameras that send the standard ObjectAdded event.
class StandardDriver extends CameraDriver {
  StandardDriver(super.command);
}

/// Nikon: listens for USB interrupt events and polls OP_NIKON_GET_EVENT (0x90C7).
class NikonDriver extends CameraDriver {
  NikonDriver(super.command);

  @override
  Future<void> start() async {
    // Poll OP_NIKON_GET_EVENT (0x90C7) as a backup to USB interrupt events.
    pollEvery(const Duration(milliseconds: 1000), _readNikonEvents);
  }

  Future<void> _readNikonEvents() async {
    final reply = await command(0x90C7, []);
    final data = reply.data;
    if (!reply.ok || data == null || data.length < 2) return;
    final view = ByteData.sublistView(data);
    final count = view.getUint16(0, Endian.little);
    var offset = 2;
    for (var i = 0; i < count; i++) {
      if (offset + 6 > data.length) break;
      final code = view.getUint16(offset, Endian.little);
      final param = view.getUint32(offset + 2, Endian.little);
      onEvent(code, [param]);
      offset += 6;
    }
  }
}

class CanonEosDriver extends CameraDriver {
  CanonEosDriver(super.command);

  @override
  Future<void> start() async {
    if (!(await command(0x9114, [1])).ok) {
      throw StateError('Canon: could not enable remote mode.');
    }
    if (!(await command(0x9115, [1])).ok) {
      throw StateError('Canon: could not enable event mode.');
    }
    // The first reply lists the camera's current state, so discard it.
    await command(0x9116, []);
    pollEvery(const Duration(milliseconds: 500), _readEvents);
  }

  Future<void> _readEvents() async {
    final reply = await command(0x9116, []);
    final data = reply.data;
    if (!reply.ok || data == null) return;
    final view = ByteData.sublistView(data);
    var o = 0;
    while (o + 8 <= data.length) {
      final size = view.getUint32(o, Endian.little);
      final type = view.getUint32(o + 4, Endian.little);
      if (size < 8 || o + size > data.length || type == 0) break;
      // ObjectAddedEx (32 and 64 bit variants)
      if ((type == 0xC181 || type == 0xC1A7) && size >= 12) {
        emit(view.getUint32(o + 8, Endian.little));
      }
      o += size;
    }
  }

  @override
  Future<void> dispose() async {
    stopPolling();
    try {
      // Hand control back to the camera.
      await command(0x9115, [0]).timeout(const Duration(seconds: 2));
      await command(0x9114, [0]).timeout(const Duration(seconds: 2));
    } catch (_) {
      // The camera may already be unplugged.
    }
    await super.dispose();
  }
}

class SonyDriver extends CameraDriver {
  SonyDriver(super.command);

  @override
  Future<void> start() async {
    await _require(0x9201, [1, 0, 0]);
    await _require(0x9201, [2, 0, 0]);
    await _require(0x9202, [0xC8]);
    await _require(0x9201, [3, 0, 0]);
  }

  Future<void> _require(int op, List<int> params) async {
    if (!(await command(op, params)).ok) {
      throw StateError('Sony: PC Remote handshake failed. Check the USB mode.');
    }
  }

  @override
  void onEvent(int code, List<int> params) {
    if (code == 0xC201 && params.isNotEmpty) {
      emit(params.first);
    } else {
      super.onEvent(code, params);
    }
  }
}
