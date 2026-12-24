import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../app/api_list.dart';
import '../data/models/cameraman_login.dart';
import '../data/models/cameraman_profile.dart';
import '../data/models/cameraman_register.dart';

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

class AuthService {
  AuthService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                headers: {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: true,
        responseBody: true,
        error: true,
        logPrint: (object) => debugPrint('[API] $object'),
      ),
    );
  }

  final Dio _dio;

  /// Attempts login against [baseUrl] with [data]
  Future<AuthResult> login(CameramanLogin data, {String? baseUrl}) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');

    final targetUrl = '$cleanBase${ApiList.studioAuthLogin}';
    debugPrint('[AuthService] POST Login API URL: $targetUrl');

    try {
      final response = await _dio.post<dynamic>(
        targetUrl,
        data: data.toJson(),
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return _parseAuthResponse(
          response.data,
          defaultUsername: data.username,
          fallbackMessage: 'Login successful',
        );
      }
      throw const AuthException('Login failed.');
    } on DioException catch (e) {
      debugPrint('[AuthService] Login Error: ${e.message}');
      throw _handleDioException(e);
    }
  }

  /// Attempts registration against [baseUrl] with [data]
  Future<AuthResult> register(
    CameramanRegister data, {
    String? baseUrl,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');

    final targetUrl = '$cleanBase${ApiList.studioAuthRegister}';
    debugPrint('[AuthService] POST Register API URL: $targetUrl');

    try {
      final response = await _dio.post<dynamic>(
        targetUrl,
        data: data.toJson(),
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        return _parseAuthResponse(
          response.data,
          defaultUsername: data.username,
          defaultEmail: data.email,
          defaultFirstName: data.firstName,
          defaultLastName: data.lastName,
          fallbackMessage: 'Registration successful! You can now log in.',
        );
      }
      throw const AuthException('Registration failed.');
    } on DioException catch (e) {
      debugPrint('[AuthService] Register Error: ${e.message}');
      throw _handleDioException(e);
    }
  }

  /// Fetches Cameraman profile details using Bearer [token]
  Future<CameramanProfile> fetchProfile({
    required String token,
    String? baseUrl,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');

    final cleanToken = token.trim();
    final authHeader = cleanToken.toLowerCase().startsWith('bearer ')
        ? cleanToken
        : 'Bearer $cleanToken';

    final options = Options(
      headers: {
        if (cleanToken.isNotEmpty) 'Authorization': authHeader,
      },
    );

    final targetUrl = '$cleanBase${ApiList.authProfile}';
    debugPrint('[AuthService] GET Profile API URL: $targetUrl');
    debugPrint('[AuthService] Sending Authorization header: $authHeader');

    try {
      final response = await _dio.get<dynamic>(
        targetUrl,
        options: options,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        Map<String, dynamic> profileMap = {};
        if (data is Map<String, dynamic>) {
          profileMap = data;
        } else if (data is Map) {
          profileMap = data.cast<String, dynamic>();
        }
        return CameramanProfile.fromJson(profileMap);
      }
      throw const AuthException('Could not fetch cameraman profile.');
    } on DioException catch (e) {
      debugPrint('[AuthService] Fetch Profile Error: ${e.message}');
      throw _handleDioException(e);
    }
  }

  /// Updates Cameraman profile details
  Future<CameramanProfile> updateProfile(
    Map<String, dynamic> updateFields, {
    required String token,
    String? baseUrl,
  }) async {
    final effectiveBase = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBase.replaceAll(RegExp(r'/+$'), '');

    final cleanToken = token.trim();
    final authHeader = cleanToken.toLowerCase().startsWith('bearer ')
        ? cleanToken
        : 'Bearer $cleanToken';

    final options = Options(
      headers: {
        if (cleanToken.isNotEmpty) 'Authorization': authHeader,
      },
    );

    final targetUrl = '$cleanBase${ApiList.authProfile}';
    debugPrint('[AuthService] PATCH Profile API URL: $targetUrl');
    debugPrint('[AuthService] Sending Authorization header: $authHeader');

    try {
      final response = await _dio.patch<dynamic>(
        targetUrl,
        data: updateFields,
        options: options,
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final data = response.data;
        Map<String, dynamic> profileMap = {};
        if (data is Map<String, dynamic>) {
          profileMap = data;
        } else if (data is Map) {
          profileMap = data.cast<String, dynamic>();
        }
        return CameramanProfile.fromJson(profileMap);
      }
      throw const AuthException('Could not update cameraman profile.');
    } on DioException catch (e) {
      debugPrint('[AuthService] Update Profile Error: ${e.message}');
      throw _handleDioException(e);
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

    // Common token field names in DRF / SimpleJWT / Djoser / FastAPI / Node
    final token = (map['token'] ??
            map['access'] ??
            map['auth_token'] ??
            map['key'] ??
            map['accessToken'] ??
            map['jwt'])
        ?.toString();

    // Nested user object check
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

  /// Parses error responses from Django REST Framework, Djoser, or standard REST APIs
  AuthException _handleDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const AuthException('Server connection timed out. Check your network or URL.');
    }

    if (e.type == DioExceptionType.connectionError) {
      return const AuthException('Unable to reach server. Verify your API Base URL.');
    }

    final response = e.response;
    if (response != null) {
      final statusCode = response.statusCode;
      final data = response.data;

      String message = 'Authentication failed (HTTP $statusCode).';
      final fieldErrors = <String, List<String>>{};

      if (data is Map) {
        final map = data.cast<String, dynamic>();

        // Check for DRF/Djoser error keys: 'detail', 'non_field_errors', 'message', 'error'
        if (map.containsKey('detail') && map['detail'] != null) {
          message = map['detail'].toString();
        } else if (map.containsKey('message') && map['message'] != null) {
          message = map['message'].toString();
        } else if (map.containsKey('error') && map['error'] != null) {
          message = map['error'].toString();
        } else if (map.containsKey('non_field_errors')) {
          final errs = map['non_field_errors'];
          if (errs is List) {
            message = errs.join(', ');
          } else {
            message = errs.toString();
          }
        }

        // Collect field specific errors (e.g., username: ["Already exists"])
        map.forEach((key, val) {
          if (val is List) {
            fieldErrors[key] = val.map((item) => item.toString()).toList();
          } else if (val is String) {
            fieldErrors[key] = [val];
          }
        });

        // If field errors exist, construct clear aggregated message
        if (fieldErrors.isNotEmpty && !map.containsKey('detail') && !map.containsKey('message')) {
          final summary = fieldErrors.entries
              .map((e) => '${e.key}: ${e.value.join(", ")}')
              .join('\n');
          message = summary;
        }
      } else if (data is String && data.isNotEmpty) {
        message = data;
      }

      return AuthException(
        message,
        statusCode: statusCode,
        fieldErrors: fieldErrors.isNotEmpty ? fieldErrors : null,
      );
    }

    return AuthException(e.message ?? 'An unexpected network error occurred.');
  }
}
