import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/album_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/ftp_receive_provider.dart';
import '../providers/photo_library_provider.dart';
import '../providers/ptp_ip_import_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/upload_provider.dart';
import '../providers/usb_import_provider.dart';
import '../ui/auth_gate.dart';
import '../ui/screens/splash_screen.dart';
import 'app_dependencies.dart';

class DslrBridgeApp extends StatelessWidget {
  const DslrBridgeApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: deps.settings),
        ChangeNotifierProvider<AuthProvider>.value(value: deps.auth),
        ChangeNotifierProvider<PhotoLibraryProvider>.value(value: deps.library),
        ChangeNotifierProvider<AlbumProvider>.value(value: deps.albumProvider),
        ChangeNotifierProvider<UploadProvider>(
          create: (_) => UploadProvider(
            library: deps.library,
            settings: deps.settings,
            repository: deps.repository,
            service: deps.uploadService,
            connectivity: deps.connectivity,
          ),
        ),
        ChangeNotifierProvider<UsbImportProvider>(
          create: (_) => UsbImportProvider(
            staging: deps.staging,
            library: deps.library,
            usb: deps.usb,
            albumService: deps.albumProvider.albumService,
            settings: deps.settings,
          ),
        ),
        ChangeNotifierProvider<PtpIpImportProvider>(
          create: (_) => PtpIpImportProvider(
            staging: deps.staging,
            library: deps.library,
            discovery: deps.ptpIpDiscovery,
            albumService: deps.albumProvider.albumService,
            settings: deps.settings,
          ),
        ),
        ChangeNotifierProvider<FtpReceiveProvider>(
          create: (_) => FtpReceiveProvider(
            settings: deps.settings,
            staging: deps.staging,
            library: deps.library,
            networkInfo: deps.networkInfo,
            platform: deps.platform,
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        home: const SplashScreen(next: AuthGate()),
      ),
    );
  }
}
