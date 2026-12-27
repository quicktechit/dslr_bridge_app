import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../app/api_list.dart';
import '../../services/api_service.dart';
import '../models/cameraman_login.dart';
import '../models/cameraman_profile.dart';
import '../models/cameraman_register.dart';

class AuthResult {
  const AuthResult({
    required this.success,
    this.token,
    this.username,
    this.email,
    this.firstName,
    this.lastName,
    this.message,
    this.rawResponse,
  });

  final bool success;
  final String? token;
  final String? username;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? message;
  final Map<String, dynamic>? rawResponse;
}

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode, this.fieldErrors});

  final String message;
  final int? statusCode;
  final Map<String, List<String>>? fieldErrors;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository({ApiService? apiService, Dio? dio})
      : _apiService = apiService ?? ApiService(dio: dio);

  final ApiService _apiService;

  ApiService get apiService => _apiService;

  /// Attempts login against [baseUrl] with [data]
  Future<AuthResult> login(CameramanLogin data, {String? baseUrl}) async {
    try {
      final responseData = await _apiService.post(
        ApiList.studioAuthLogin,
        data: data.toJson(),
      );

      return _parseAuthResponse(
        responseData,
        defaultUsername: data.username,
        fallbackMessage: 'Login successful',
      );
    } catch (e) {
      debugPrint('[AuthRepository] Login Error: $e');
      throw AuthException(e.toString());
    }
  }

  /// Attempts registration against [baseUrl] with [data]
  Future<AuthResult> register(
    CameramanRegister data, {
    String? baseUrl,
  }) async {
    try {
      final responseData = await _apiService.post(
        ApiList.studioAuthRegister,
        data: data.toJson(),
      );

      return _parseAuthResponse(
        responseData,
        defaultUsername: data.username,
        defaultEmail: data.email,
        defaultFirstName: data.firstName,
        defaultLastName: data.lastName,
        fallbackMessage: 'Registration successful! You can now log in.',
      );
    } catch (e) {
      debugPrint('[AuthRepository] Register Error: $e');
      throw AuthException(e.toString());
    }
  }

  /// Fetches Cameraman profile details using optional Bearer [token]
  Future<CameramanProfile> fetchProfile({
    String? token,
    String? baseUrl,
  }) async {
    try {
      final responseData = await _apiService.get(
        ApiList.authProfile,
      );

      Map<String, dynamic> profileMap = {};
      if (responseData is Map<String, dynamic>) {
        profileMap = responseData;
      } else if (responseData is Map) {
        profileMap = responseData.cast<String, dynamic>();
      }
      return CameramanProfile.fromJson(profileMap);
    } catch (e) {
      debugPrint('[AuthRepository] Fetch Profile Error: $e');
      throw AuthException(e.toString());
    }
  }

  /// Updates Cameraman profile details using optional Bearer [token]
  Future<CameramanProfile> updateProfile(
    Map<String, dynamic> updateFields, {
    String? token,
    String? baseUrl,
  }) async {
    try {
      final responseData = await _apiService.patch(
        ApiList.authProfile,
        data: updateFields,
      );

      Map<String, dynamic> profileMap = {};
      if (responseData is Map<String, dynamic>) {
        profileMap = responseData;
      } else if (responseData is Map) {
        profileMap = responseData.cast<String, dynamic>();
      }
      return CameramanProfile.fromJson(profileMap);
    } catch (e) {
      debugPrint('[AuthRepository] Update Profile Error: $e');
      throw AuthException(e.toString());
    }
  }

  /// Extracts token, user fields, and messages from various API response shapes
  AuthResult _parseAuthResponse(
    dynamic responseData, {
    String? defaultUsername,
    String? defaultEmail,
    String? defaultFirstName,
    String? defaultLastName,
    required String fallbackMessage,
  }) {
    Map<String, dynamic> map = {};
    if (responseData is Map<String, dynamic>) {
      map = responseData;
    } else if (responseData is Map) {
      map = responseData.cast<String, dynamic>();
    }

    final token = (map['token'] ??
            map['access'] ??
            map['auth_token'] ??
            map['key'] ??
            map['accessToken'] ??
            map['jwt'])
        ?.toString();

    final userObj = map['user'] is Map
        ? (map['user'] as Map).cast<String, dynamic>()
        : map['cameraman'] is Map
            ? (map['cameraman'] as Map).cast<String, dynamic>()
            : map;

    final username = (userObj['username'] ?? defaultUsername)?.toString();
    final email = (userObj['email'] ?? defaultEmail)?.toString();
    final firstName = (userObj['first_name'] ?? userObj['firstName'] ?? defaultFirstName)?.toString();
    final lastName = (userObj['last_name'] ?? userObj['lastName'] ?? defaultLastName)?.toString();
    final message = (map['message'] ?? map['detail'] ?? fallbackMessage).toString();

    return AuthResult(
      success: true,
      token: token,
      username: username,
      email: email,
      firstName: firstName,
      lastName: lastName,
      message: message,
      rawResponse: map,
    );
  }
}

typedef AuthService = AuthRepository;
