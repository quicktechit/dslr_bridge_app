import 'package:shared_preferences/shared_preferences.dart';

import '../data/local/database_helper.dart';
import '../data/repositories/album_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/photo_repository.dart';
import '../data/repositories/upload_repository.dart';
import '../providers/album_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/photo_library_provider.dart';
import '../providers/settings_provider.dart';
import '../services/api_service.dart';
import '../services/camera/ptp_ip/ptp_ip_discovery.dart';
import '../services/camera/usb/usb_camera_service.dart';
import '../services/connectivity_service.dart';
import '../services/network_info_service.dart';
import '../services/platform_bridge.dart';
import '../services/staging_service.dart';

/// Builds the object graph once at start-up. Providers are created from
/// these in `app.dart`.
class AppDependencies {
  AppDependencies._({
    required this.apiService,
    required this.settings,
    required this.auth,
    required this.repository,
    required this.albumRepository,
    required this.staging,
    required this.library,
    required this.albumProvider,
    required this.connectivity,
    required this.uploadRepository,
    required this.networkInfo,
    required this.platform,
    required this.usb,
    required this.ptpIpDiscovery,
  });

  final ApiService apiService;
  final SettingsProvider settings;
  final AuthProvider auth;
  final PhotoRepository repository;
  final AlbumRepository albumRepository;
  final StagingService staging;
  final PhotoLibraryProvider library;
  final AlbumProvider albumProvider;
  final ConnectivityService connectivity;
  final UploadRepository uploadRepository;
  final NetworkInfoService networkInfo;
  final PlatformBridge platform;
  final UsbCameraService usb;
  final PtpIpDiscovery ptpIpDiscovery;

  UploadRepository get uploadService => uploadRepository;

  static Future<AppDependencies> create() async {
    final prefs = await SharedPreferences.getInstance();
    final dbHelper = DatabaseHelper();
    final repository = PhotoRepository(dbHelper);
    final staging = StagingService(repository);
    final networkInfo = NetworkInfoService();

    final settings = SettingsProvider(prefs);
    final apiService = ApiService(tokenProvider: () => settings.token);

    final albumRepository = AlbumRepository(helper: dbHelper, apiService: apiService);

    final auth = AuthProvider(
      settings: settings,
      authRepository: AuthRepository(apiService: apiService),
      prefs: prefs,
    );

    final albumProvider = AlbumProvider(
      albumRepository: albumRepository,
      settings: settings,
    );

    final uploadRepository = UploadRepository(apiService: apiService);

    final deps = AppDependencies._(
      apiService: apiService,
      settings: settings,
      auth: auth,
      repository: repository,
      albumRepository: albumRepository,
      staging: staging,
      library: PhotoLibraryProvider(repository, staging),
      albumProvider: albumProvider,
      connectivity: ConnectivityService(),
      uploadRepository: uploadRepository,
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
