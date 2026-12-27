import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/cameraman_login.dart';
import '../data/models/cameraman_profile.dart';
import '../data/models/cameraman_register.dart';
import '../data/repositories/auth_repository.dart';
import 'settings_provider.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required SettingsProvider settings,
    AuthRepository? authRepository,
    AuthRepository? authService,
    SharedPreferences? prefs,
  })  : _settings = settings,
        _authRepository = authRepository ?? authService ?? AuthRepository(),
        _prefs = prefs {
    _loadStoredUser();
  }

  static const _kUsername = 'auth_username';
  static const _kEmail = 'auth_email';
  static const _kFirstName = 'auth_first_name';
  static const _kLastName = 'auth_last_name';

  final SettingsProvider _settings;
  final AuthRepository _authRepository;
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
      final loginData = CameramanLogin(username: username, password: password);
      final result = await _authRepository.login(loginData, baseUrl: effectiveBaseUrl);

      _username = result.username ?? username;
      _email = result.email ?? _email ?? '$username@studio.com';
      _firstName = result.firstName ?? _firstName;
      _lastName = result.lastName ?? _lastName;
      _successMessage = result.message ?? 'Login successful!';

      final tokenToSave = result.token ?? 'session_token';
      await _settings.saveToken(tokenToSave);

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
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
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
      final result = await _authRepository.register(registerData, baseUrl: effectiveBaseUrl);

      _username = result.username ?? registerData.username;
      _email = result.email ?? registerData.email;
      _firstName = result.firstName ?? registerData.firstName;
      _lastName = result.lastName ?? registerData.lastName;
      _successMessage = result.message ?? 'Registration successful!';

      final tokenToSave = result.token ?? 'session_token';
      await _settings.saveToken(tokenToSave);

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
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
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

    // Clear stored token
    await _settings.saveToken('');

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.remove(_kUsername);
    await prefs.remove(_kEmail);
    await prefs.remove(_kFirstName);
    await prefs.remove(_kLastName);

    notifyListeners();
  }

  /// Fetches profile data from backend
  Future<bool> fetchProfile() async {
    if (!isLoggedIn) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetchedProfile = await _authRepository.fetchProfile(
        baseUrl: _settings.baseUrl,
      );

      _profile = fetchedProfile;
      _username = fetchedProfile.username;
      _email = fetchedProfile.email;
      _firstName = fetchedProfile.firstName;
      _lastName = fetchedProfile.lastName;

      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Updates profile details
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
      final updateFields = <String, dynamic>{
        if (firstName != null) 'first_name': firstName,
        if (lastName != null) 'last_name': lastName,
        if (email != null) 'email': email,
      };

      final updatedProfile = await _authRepository.updateProfile(
        updateFields,
        baseUrl: _settings.baseUrl,
      );

      _profile = updatedProfile;
      _firstName = updatedProfile.firstName ?? firstName ?? _firstName;
      _lastName = updatedProfile.lastName ?? lastName ?? _lastName;
      _email = updatedProfile.email ?? email ?? _email;
      _successMessage = 'Profile updated successfully!';

      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Failed to update profile';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
