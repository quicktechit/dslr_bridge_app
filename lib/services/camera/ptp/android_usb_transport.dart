import 'dart:typed_data';

import 'package:dslr_bridge/services/camera/usb/usb_channel.dart';

import '../ptp/ptp_transport.dart';


/// PTP over USB on Android. The native side (UsbPtpHandler.kt) performs the
/// bulk transfers; everything above it is shared with PTP/IP.
class AndroidUsbTransport implements PtpTransport {
  AndroidUsbTransport(this._usb);

  final UsbChannel _usb;

  @override
  Future<PtpResult> transact(
    int opCode,
    List<int> params, {
    String? saveToPath,
    Uint8List? payload,
    TransferProgress? onProgress,
  }) async {
    _usb.onProgress = onProgress;
    try {
      return await _usb.transact(
        opCode,
        params,
        saveToPath: saveToPath,
        payload: payload,
      );
    } finally {
      _usb.onProgress = null;
    }
  }

  @override
  Future<void> close() => _usb.disconnect();
}
