import '../data/models/photo_record.dart';
import '../services/camera/usb/usb_camera_service.dart';
import 'camera_browser_provider.dart';

/// Option 1: USB-C / OTG + PTP/MTP (wired).
///
/// detect device -> grant permission -> read camera contents -> select ->
/// Import to App (source = "usb").
class UsbImportProvider extends CameraBrowserProvider {
  UsbImportProvider({
    required super.staging,
    required super.library,
    required UsbCameraService usb,
    super.albumService,
    super.settings,
  })  : _usb = usb,
        super(source: PhotoSource.usb);

  final UsbCameraService _usb;

  List<UsbCameraDevice> _devices = const [];
  bool _scanned = false;

  List<UsbCameraDevice> get devices => _devices;
  bool get hasScanned => _scanned;
  bool get isSupported => _usb.isSupported;

  Future<void> scan() async {
    if (isConnected || hasCompletedFullCardRead || files.isNotEmpty) return;
    setBusy('Looking for a camera on the USB port...');
    try {
      _devices = await _usb.scan();
      _scanned = true;
      setBusy(null);
      // A single camera: skip the picker.
      if (_devices.length == 1) {
        await connect(_devices.first);
      }
    } catch (e) {
      _scanned = true;
      setError(e);
    }
  }

  Future<void> connect(UsbCameraDevice device) async {
    if (isConnected && hasCompletedFullCardRead) return;
    setBusy('Connecting to ${device.name}...');
    try {
      final connection = await _usb.connect(device);
      await attach(connection);
    } catch (e) {
      setError(e);
    }
  }
}
