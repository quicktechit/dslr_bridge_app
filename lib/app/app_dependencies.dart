import 'package:shared_preferences/shared_preferences.dart';

import '../data/local/database_helper.dart';
import '../data/repositories/album_repository.dart';
import '../data/repositories/photo_repository.dart';
import '../providers/album_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/photo_library_provider.dart';
import '../providers/settings_provider.dart';
import '../services/album_service.dart';
import '../services/auth_service.dart';
import '../services/camera/ptp_ip/ptp_ip_discovery.dart';
import '../services/camera/usb/usb_camera_service.dart';
import '../services/connectivity_service.dart';
import '../services/network_info_service.dart';
import '../services/platform_bridge.dart';
import '../services/staging_service.dart';
import '../services/upload_service.dart';

/// Builds the object graph once at start-up. Providers are created from
/// these in `app.dart`.
class AppDependencies {
  AppDependencies._({
    required this.settings,
    required this.auth,
    required this.repository,
    required this.albumRepository,
    required this.staging,
    required this.library,
    required this.albumProvider,
    required this.connectivity,
    required this.uploadService,
    required this.networkInfo,
    required this.platform,
    required this.usb,
    required this.ptpIpDiscovery,
  });

  final SettingsProvider settings;
  final AuthProvider auth;
  final PhotoRepository repository;
  final AlbumRepository albumRepository;
  final StagingService staging;
  final PhotoLibraryProvider library;
  final AlbumProvider albumProvider;
  final ConnectivityService connectivity;
  final UploadService uploadService;
  final NetworkInfoService networkInfo;
  final PlatformBridge platform;
  final UsbCameraService usb;
  final PtpIpDiscovery ptpIpDiscovery;

  static Future<AppDependencies> create() async {
    final prefs = await SharedPreferences.getInstance();
    final dbHelper = DatabaseHelper();
    final repository = PhotoRepository(dbHelper);
    final albumRepository = AlbumRepository(dbHelper);
    final staging = StagingService(repository);
    final networkInfo = NetworkInfoService();

    final settings = SettingsProvider(prefs);
    final auth = AuthProvider(
      settings: settings,
      authService: AuthService(),
      prefs: prefs,
    );

    final albumProvider = AlbumProvider(
      albumService: AlbumService(),
      settings: settings,
    );

    final deps = AppDependencies._(
      settings: settings,
      auth: auth,
      repository: repository,
      albumRepository: albumRepository,
      staging: staging,
      library: PhotoLibraryProvider(repository, staging),
      albumProvider: albumProvider,
      connectivity: ConnectivityService(),
      uploadService: UploadService(),
      networkInfo: networkInfo,
      platform: PlatformBridge(),
      usb: UsbCameraService(),
      ptpIpDiscovery: PtpIpDiscovery(networkInfo),
    );
    await deps.library.load();
    await deps.albumProvider.loadAlbums();
    return deps;
  }
}
