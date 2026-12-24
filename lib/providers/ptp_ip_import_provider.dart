import '../data/models/photo_record.dart';
import '../services/camera/ptp/ptp_camera.dart';
import '../services/camera/ptp_ip/ptp_ip_discovery.dart';
import '../services/camera/ptp_ip/ptp_ip_transport.dart';
import 'camera_browser_provider.dart';

/// Option 2: Wi-Fi + PTP/IP (wireless pull).
///
/// join camera Wi-Fi -> discover camera IP -> open PTP/IP session ->
/// browse thumbnails -> Import to App (source = "ptpip") -> close session.
class PtpIpImportProvider extends CameraBrowserProvider {
  PtpIpImportProvider({
    required super.staging,
    required super.library,
    required PtpIpDiscovery discovery,
    super.albumService,
    super.settings,
  })  : _discovery = discovery,
        super(source: PhotoSource.ptpip);

  final PtpIpDiscovery _discovery;

  List<String> _found = const [];
  bool _discovering = false;
  bool _discovered = false;

  List<String> get foundHosts => _found;
  bool get discovering => _discovering;
  bool get hasDiscovered => _discovered;

  @override
  bool get disconnectAfterImport => true;

  @override
  String get postImportHint =>
      ' Camera session closed. If you were on the camera\'s Wi-Fi, switch back '
      'to mobile data or your regular Wi-Fi before uploading.';

  Future<void> discover() async {
    if (_discovering) return;
    _discovering = true;
    _discovered = false;
    setBusy('Searching for the camera...');
    try {
      _found = await _discovery.discover();
      _discovered = true;
    } catch (_) {
      _found = const [];
      _discovered = true;
    }
    _discovering = false;
    setBusy(null);
    if (_found.length == 1) {
      await connectTo(_found.first);
    }
  }

  Future<void> connectTo(String host) async {
    final address = host.trim();
    if (address.isEmpty) return;
    setBusy('Connecting to $address...');
    try {
      final transport = await PtpIpTransport.connect(host: address);
      final camera = PtpCamera(transport, label: address);
      try {
        await camera.openSession();
      } catch (_) {
        await camera.close();
        rethrow;
      }
      await attach(camera);
    } catch (e) {
      setError(e);
    }
  }
}
