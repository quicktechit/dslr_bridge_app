import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/cameraman_profile.dart';
import '../data/models/cameraman_register.dart';
import '../services/auth_service.dart';
import 'settings_provider.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required SettingsProvider settings,
    AuthService? authService,
    SharedPreferences? prefs,
  })  : _settings = settings,
        _authService = authService ?? AuthService(),
        _prefs = prefs {
    _loadStoredUser();
  }

  static const _kUsername = 'auth_username';
  static const _kEmail = 'auth_email';
  static const _kFirstName = 'auth_first_name';
  static const _kLastName = 'auth_last_name';

  final SettingsProvider _settings;
  final AuthService _authService;
  final SharedPreferences? _prefs;

  String? _username;
  String? _email;
  String? _firstName;
  String? _lastName;
  CameramanProfile? _profile;

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  String? get username => _profile?.username ?? _username;
  String? get email => _profile?.email ?? _email;
  String? get firstName => _profile?.firstName ?? _firstName;
  String? get lastName => _profile?.lastName ?? _lastName;
  CameramanProfile? get profile => _profile;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  /// Returns true if user has a valid stored token in settings or logged in session
  bool get isLoggedIn => _settings.token.isNotEmpty;

  String get displayName {
    if (_profile != null && _profile!.fullName.isNotEmpty) {
      return _profile!.fullName;
    }
    if (_firstName != null && _firstName!.isNotEmpty) {
      final last = _lastName != null && _lastName!.isNotEmpty ? ' $_lastName' : '';
      return '$_firstName$last';
    }
    if (_username != null && _username!.isNotEmpty) {
      return _username!;
    }
    return 'Cameraman';
  }

  Future<void> _loadStoredUser() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _username = prefs.getString(_kUsername);
    _email = prefs.getString(_kEmail);
    _firstName = prefs.getString(_kFirstName);
    _lastName = prefs.getString(_kLastName);
    notifyListeners();
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  Future<bool> login({
    required String username,
    required String password,
    String? baseUrl,
  }) async {
    final effectiveBaseUrl = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : _settings.baseUrl;
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      // --- DEMO MODE: Network API call commented out ---
      // final loginData = CameramanLogin(username: username, password: password);
      // final result = await _authService.login(loginData, baseUrl: effectiveBaseUrl);

      _username = username.isNotEmpty ? username : 'khan';
      _email = 'khan@studio.com';
      _firstName = 'Khan';
      _lastName = 'Cameraman';
      _successMessage = 'Demo login successful!';

      const tokenToSave = 'demo_token_12345';
      await _settings.saveBackend(baseUrl: effectiveBaseUrl, token: tokenToSave);

      // Persist user profile details
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      if (_username != null) await prefs.setString(_kUsername, _username!);
      if (_email != null) await prefs.setString(_kEmail, _email!);
      if (_firstName != null) await prefs.setString(_kFirstName, _firstName!);
      if (_lastName != null) await prefs.setString(_kLastName, _lastName!);

      _profile = CameramanProfile(
        id: '1',
        username: _username!,
        email: _email,
        firstName: _firstName,
        lastName: _lastName,
        fullName: displayName,
        isActive: true,
        isStaff: true,
        dateJoined: DateTime.now(),
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required CameramanRegister registerData,
    String? baseUrl,
  }) async {
    final effectiveBaseUrl = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : _settings.baseUrl;
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      // --- DEMO MODE: Network API call commented out ---
      // final result = await _authService.register(registerData, baseUrl: effectiveBaseUrl);

      _username = registerData.username;
      _email = registerData.email;
      _firstName = registerData.firstName;
      _lastName = registerData.lastName;
      _successMessage = 'Demo registration successful!';

      const tokenToSave = 'demo_token_12345';
      await _settings.saveBackend(baseUrl: effectiveBaseUrl, token: tokenToSave);

      final prefs = _prefs ?? await SharedPreferences.getInstance();
      if (_username != null) await prefs.setString(_kUsername, _username!);
      if (_email != null) await prefs.setString(_kEmail, _email!);
      if (_firstName != null) await prefs.setString(_kFirstName, _firstName!);
      if (_lastName != null) await prefs.setString(_kLastName, _lastName!);

      _profile = CameramanProfile(
        id: '1',
        username: _username!,
        email: _email,
        firstName: _firstName,
        lastName: _lastName,
        fullName: displayName,
        isActive: true,
        isStaff: false,
        dateJoined: DateTime.now(),
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'An unexpected error occurred: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _username = null;
    _email = null;
    _firstName = null;
    _lastName = null;
    _profile = null;
    _errorMessage = null;
    _successMessage = null;

    // Clear token in settings while preserving base URL
    await _settings.saveBackend(baseUrl: _settings.baseUrl, token: '');

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.remove(_kUsername);
    await prefs.remove(_kEmail);
    await prefs.remove(_kFirstName);
    await prefs.remove(_kLastName);

    notifyListeners();
  }

  /// Fetches profile data (Mocked for Demo Mode)
  Future<bool> fetchProfile() async {
    if (!isLoggedIn) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // --- DEMO MODE: Network API call commented out ---
      // final fetchedProfile = await _authService.fetchProfile(
      //   baseUrl: _settings.baseUrl,
      //   token: _settings.token,
      // );

      _profile ??= CameramanProfile(
        id: '1',
        username: _username ?? 'khan',
        email: _email ?? 'khan@studio.com',
        firstName: _firstName ?? 'Khan',
        lastName: _lastName ?? 'Cameraman',
        fullName: displayName,
        isActive: true,
        isStaff: true,
        dateJoined: DateTime.now(),
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Updates profile details (Mocked for Demo Mode)
  Future<bool> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
  }) async {
    if (!isLoggedIn) return false;

    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      // --- DEMO MODE: Network API call commented out ---
      // final updatedProfile = await _authService.updateProfile(
      //   updateFields,
      //   baseUrl: _settings.baseUrl,
      //   token: _settings.token,
      // );

      _firstName = firstName ?? _firstName;
      _lastName = lastName ?? _lastName;
      _email = email ?? _email;
      if (_profile != null) {
        _profile = _profile!.copyWith(
          firstName: _firstName,
          lastName: _lastName,
          email: _email,
          fullName: '${_firstName ?? ''} ${_lastName ?? ''}'.trim(),
        );
      }
      _successMessage = 'Profile updated (Demo Mode)!';

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update profile';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
