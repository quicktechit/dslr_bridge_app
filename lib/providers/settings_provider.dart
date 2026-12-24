import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../services/upload_service.dart';

/// Persisted user settings: backend, upload mode and FTP credentials.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._prefs) {
    var password = _prefs.getString(_kFtpPassword);
    if (password == null) {
      password = _randomPassword();
      unawaited(_prefs.setString(_kFtpPassword, password));
    }
    _ftpPassword = password;
  }

  static const _kBaseUrl = 'backend_base_url';
  static const _kToken = 'backend_token';
  static const _kMode = 'upload_mode';
  static const _kFtpUser = 'ftp_user';
  static const _kFtpPassword = 'ftp_password';
  static const _kFtpPort = 'ftp_port';

  final SharedPreferences _prefs;
  late String _ftpPassword;

  String get baseUrl => _prefs.getString(_kBaseUrl) ?? AppConstants.defaultBaseUrl;
  String get token => _prefs.getString(_kToken) ?? '';
  UploadMode get uploadMode => UploadMode.fromName(_prefs.getString(_kMode));

  String get ftpUser => _prefs.getString(_kFtpUser) ?? AppConstants.defaultFtpUser;
  String get ftpPassword => _ftpPassword;
  int get ftpPort => _prefs.getInt(_kFtpPort) ?? AppConstants.defaultFtpPort;

  bool get isConfigured {
    final uri = Uri.tryParse(baseUrl);
    return uri != null && uri.hasScheme && uri.host.isNotEmpty;
  }

  String get apiHost => Uri.tryParse(baseUrl)?.host ?? '';

  UploadConfig get uploadConfig => UploadConfig(
        baseUrl: baseUrl,
        token: token.isEmpty ? null : token,
        mode: uploadMode,
      );

  Future<void> saveBackend({String? baseUrl, required String token}) async {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      await _prefs.setString(_kBaseUrl, baseUrl.trim());
    }
    await _prefs.setString(_kToken, token.trim());
    notifyListeners();
  }

  Future<void> setUploadMode(UploadMode mode) async {
    await _prefs.setString(_kMode, mode.name);
    notifyListeners();
  }

  Future<void> saveFtp({
    required String user,
    required int port,
  }) async {
    await _prefs.setString(_kFtpUser, user.trim().isEmpty ? AppConstants.defaultFtpUser : user.trim());
    await _prefs.setInt(_kFtpPort, port);
    notifyListeners();
  }

  Future<void> regenerateFtpPassword() async {
    _ftpPassword = _randomPassword();
    await _prefs.setString(_kFtpPassword, _ftpPassword);
    notifyListeners();
  }

  static String _randomPassword() {
    const chars = 'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(8, (_) => chars[random.nextInt(chars.length)]).join();
  }
}
