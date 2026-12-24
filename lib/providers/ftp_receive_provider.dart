import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/models/photo_record.dart';
import '../services/ftp/embedded_ftp_server.dart';
import '../services/network_info_service.dart';
import '../services/platform_bridge.dart';
import '../services/staging_service.dart';
import 'photo_library_provider.dart';
import 'settings_provider.dart';

/// Option 4: in-app FTP server (wireless push).
///
/// Start Server -> show IP/port/user/password -> camera STORs files ->
/// each finished upload is renamed from `.tmp`, saved as STAGED
/// (source = "ftp") and appears in the review grid straight away.
class FtpReceiveProvider extends ChangeNotifier {
  FtpReceiveProvider({
    required this.settings,
    required this.staging,
    required this.library,
    required this.networkInfo,
    required this.platform,
  });

  final SettingsProvider settings;
  final StagingService staging;
  final PhotoLibraryProvider library;
  final NetworkInfoService networkInfo;
  final PlatformBridge platform;

  EmbeddedFtpServer? _server;
  bool _running = false;
  bool _starting = false;
  bool _disposed = false;
  String? _error;
  List<LocalAddress> _addresses = const [];
  int _received = 0;
  int _duplicates = 0;
  int _clients = 0;
  final List<String> _log = [];

  // Credentials are frozen while the server runs so the camera config stays valid.
  String _user = '';
  String _password = '';
  int _port = 0;

  bool get isRunning => _running;
  bool get isStarting => _starting;
  String? get error => _error;
  List<LocalAddress> get addresses => _addresses;
  String? get primaryIp => _addresses.isEmpty ? null : _addresses.first.ip;
  int get received => _received;
  int get duplicates => _duplicates;
  int get clients => _clients;
  List<String> get log => List.unmodifiable(_log);

  String get user => _running ? _user : settings.ftpUser;
  String get password => _running ? _password : settings.ftpPassword;
  int get port => _running ? _port : settings.ftpPort;

  Future<void> start() async {
    if (_running || _starting) return;
    _starting = true;
    _error = null;
    _notify();

    try {
      await platform.ensureNotificationPermission();
      _addresses = await networkInfo.localAddresses();
      final dir = await staging.stagingDir();

      _user = settings.ftpUser;
      _password = settings.ftpPassword;
      _port = settings.ftpPort;

      final server = EmbeddedFtpServer(
        port: _port,
        username: _user,
        password: _password,
        tempDir: dir,
        onFile: _onFile,
        onLog: _addLog,
        onClientCount: (count) {
          _clients = count;
          _notify();
        },
      );
      await server.start();
      _server = server;
      _running = true;
      _received = 0;
      _duplicates = 0;

      // Keep the transfer alive: wake-lock everywhere, foreground service on Android.
      await WakelockPlus.enable();
      await platform.startKeepAlive(
        title: 'FTP receive mode',
        text: 'Waiting for photos from your camera',
      );
    } catch (e) {
      _error = 'Could not start the server: $e';
      _running = false;
      await _server?.stop();
      _server = null;
    }
    _starting = false;
    _notify();
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    _running = false;
    _clients = 0;
    await server?.stop();
    await WakelockPlus.disable();
    await platform.stopKeepAlive();
    _notify();
  }

  Future<void> refreshAddresses() async {
    _addresses = await networkInfo.localAddresses();
    _notify();
  }

  Future<void> _onFile(File tempFile, String originalName) async {
    final size = await tempFile.length();
    final now = DateTime.now();
    // Cameras do not tell us the capture time over FTP. Using the arrival
    // *day* keeps re-sends of the same file on the same day deduplicated.
    final day = DateTime(now.year, now.month, now.day);

    final target = await staging.reservePath(originalName);
    await tempFile.rename(target.path); // `.tmp` -> real extension

    final record = await staging.registerFile(
      file: target,
      originalName: originalName,
      reportedSize: size,
      dateTaken: day,
      source: PhotoSource.ftp,
    );
    if (record == null) {
      _duplicates++;
      _addLog('Skipped duplicate $originalName');
    } else {
      _received++;
      _addLog('Received $originalName');
    }
    await library.refresh(); // Review grid updates immediately
    _notify();
  }

  void _addLog(String message) {
    _log.insert(0, message);
    if (_log.length > 50) _log.removeLast();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    final server = _server;
    _server = null;
    if (server != null) {
      server.stop();
      WakelockPlus.disable();
      platform.stopKeepAlive();
    }
    super.dispose();
  }
}
