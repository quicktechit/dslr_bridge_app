import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../ptp/ptp_transport.dart';

class UsbCameraDevice {
  const UsbCameraDevice({
    required this.id,
    required this.name,
    this.vendorId = 0,
  });

  /// USB vendor id (Android only), used to pick the camera brand.
  final int vendorId;

  /// Android: `UsbDevice.deviceName`. iOS: ImageCaptureCore device id.
  final String id;
  final String name;
}

/// An event pushed by the camera over the USB interrupt endpoint.
class PtpEvent {
  const PtpEvent(this.code, this.params);
  final int code;
  final List<int> params;
}

/// Thin typed wrapper around the native USB/camera method channel.
///
/// Android implements: listDevices, connect, transact, disconnect.
/// iOS implements:     listDevices, connect, listFiles, thumbnail,
///                     download, disconnect.
class UsbChannel {
  UsbChannel() {
    _channel.setMethodCallHandler(_onNativeCall);
  }

  static const MethodChannel _channel = MethodChannel(AppConstants.usbChannel);

  /// Progress callback for the transfer that is currently running.
  TransferProgress? onProgress;

  final _events = StreamController<PtpEvent>.broadcast();
  Stream<PtpEvent> get events => _events.stream;

  Future<dynamic> _onNativeCall(MethodCall call) async {
    if (call.method == 'ptpEvent') {
      final args = call.arguments as Map<Object?, Object?>;
      _events.add(
        PtpEvent((args['code'] as num).toInt() & 0xFFFF, [
          for (final p in args['params'] as List)
            (p as num).toInt() & 0xFFFFFFFF,
        ]),
      );
    }
    if (call.method == 'downloadProgress') {
      final args = call.arguments as Map<Object?, Object?>;
      onProgress?.call(
        (args['received'] as num).toInt(),
        (args['total'] as num).toInt(),
      );
    }
  }

  Future<List<UsbCameraDevice>> listDevices() async {
    final raw = await _channel.invokeListMethod<Map<Object?, Object?>>(
          'listDevices',
        ) ??
        const <Map<Object?, Object?>>[];
    return [
      for (final m in raw)
        UsbCameraDevice(
          id: m['id'] as String,
          name: (m['name'] as String?) ?? (m['id'] as String),
          vendorId: (m['vendorId'] as num?)?.toInt() ?? 0,
        ),
    ];
  }

  Future<void> connect(String deviceId) =>
      _channel.invokeMethod<void>('connect', {'deviceId': deviceId});

  Future<void> disconnect() async {
    try {
      await _channel.invokeMethod<void>('disconnect');
    } catch (_) {
      // Already disconnected.
    }
  }

  /// Android: one raw PTP transaction.
  Future<PtpResult> transact(
    int opCode,
    List<int> params, {
    String? saveToPath,
    Uint8List? payload,
  }) async {
    final map = await _channel.invokeMapMethod<String, dynamic>('transact', {
      'opCode': opCode,
      'params': params,
      'saveToPath': saveToPath,
      'payload': payload,
    });
    if (map == null) throw PlatformException(code: 'EMPTY', message: 'No reply');
    final rawParams = (map['params'] as List?) ?? const [];
    return PtpResult(
      responseCode: (map['responseCode'] as num).toInt() & 0xFFFF,
      params: [for (final p in rawParams) (p as num).toInt() & 0xFFFFFFFF],
      data: map['data'] as Uint8List?,
    );
  }

  /// iOS: high-level calls.
  Future<T?> call<T>(String method, [Object? arguments]) =>
      _channel.invokeMethod<T>(method, arguments);
}
