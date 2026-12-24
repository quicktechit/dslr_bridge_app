import 'dart:io';

import 'package:dslr_bridge/services/camera/ptp/android_usb_transport.dart';
import 'package:dslr_bridge/services/camera/ptp/ios_camera_connection.dart';

import '../camera_connection.dart';

import 'usb_channel.dart';
import 'usb_ptp_camera.dart';

export 'usb_channel.dart' show UsbCameraDevice;

/// Wired import: USB-C / OTG on Android (PTP/MTP), ImageCaptureCore on iOS.
class UsbCameraService {
  UsbCameraService() : _usb = UsbChannel();

  final UsbChannel _usb;

  bool get isSupported => Platform.isAndroid || Platform.isIOS;

  Future<List<UsbCameraDevice>> scan() async {
    if (!isSupported) return const [];
    return _usb.listDevices();
  }

  Future<CameraConnection> connect(UsbCameraDevice device) async {
    // Android asks the user for USB permission here; iOS opens a session.
    await _usb.connect(device.id);

    if (Platform.isAndroid) {
      final camera = UsbPtpCamera(
        AndroidUsbTransport(_usb),
        label: device.name,
        vendorId: device.vendorId,
        events: _usb.events,
      );
      try {
        await camera.openSession();
      } catch (_) {
        await camera.close();
        rethrow;
      }
      return camera;
    }
    return IosCameraConnection(_usb, label: device.name);
  }
}
