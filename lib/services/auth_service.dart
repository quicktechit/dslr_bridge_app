import 'package:dio/dio.dart';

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
            );

  final Dio _dio;

  /// Known login endpoint candidate paths to try if base URL does not specify path
  static const List<String> _loginPaths = [
    '/api/cameraman/login/',
    '/cameraman/login/',
    '/api/auth/login/',
    '/auth/login/',
    '/api/login/',
    '/login/',
  ];

  /// Known register endpoint candidate paths
  static const List<String> _registerPaths = [
    '/api/cameraman/register/',
    '/cameraman/register/',
    '/api/auth/register/',
    '/auth/register/',
    '/api/register/',
    '/register/',
  ];

  /// Known profile endpoint candidate paths
  static const List<String> _profilePaths = [
    '/api/cameraman/profile/',
    '/cameraman/profile/',
    '/api/auth/user/',
    '/api/auth/me/',
    '/api/me/',
    '/api/user/',
  ];

  /// Attempts login against [baseUrl] with [data]
  Future<AuthResult> login(CameramanLogin data, {required String baseUrl}) async {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleanBase.isEmpty) {
      throw const AuthException('API Base URL is not configured.');
    }

    DioException? lastDioException;

    // If cleanBase already ends with a login path (e.g., user typed https://api.com/cameraman/login/), use it directly
    final lowerBase = cleanBase.toLowerCase();
    final pathsToTry = lowerBase.endsWith('/login') || lowerBase.endsWith('/login/')
        ? ['']
        : _loginPaths;

    for (final path in pathsToTry) {
      final targetUrl = '$cleanBase$path';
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
      } on DioException catch (e) {
        lastDioException = e;
        // If 404 (Endpoint not found), try next path option
        if (e.response?.statusCode == 404 && pathsToTry.length > 1) {
          continue;
        }
        // If invalid credentials or validation error (400, 401, 403, 422), parse backend message
        throw _handleDioException(e);
      }
    }

    if (lastDioException != null) {
      throw _handleDioException(lastDioException);
    }

    throw const AuthException('Could not connect to authentication endpoint.');
  }

  /// Attempts registration against [baseUrl] with [data]
  Future<AuthResult> register(
    CameramanRegister data, {
    required String baseUrl,
  }) async {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleanBase.isEmpty) {
      throw const AuthException('API Base URL is not configured.');
    }

    DioException? lastDioException;

    final lowerBase = cleanBase.toLowerCase();
    final pathsToTry = lowerBase.endsWith('/register') || lowerBase.endsWith('/register/')
        ? ['']
        : _registerPaths;

    for (final path in pathsToTry) {
      final targetUrl = '$cleanBase$path';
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
      } on DioException catch (e) {
        lastDioException = e;
        if (e.response?.statusCode == 404 && pathsToTry.length > 1) {
          continue;
        }
        throw _handleDioException(e);
      }
    }

    if (lastDioException != null) {
      throw _handleDioException(lastDioException);
    }

    throw const AuthException('Could not connect to registration endpoint.');
  }

  /// Fetches Cameraman profile details using Bearer [token]
  Future<CameramanProfile> fetchProfile({
    required String baseUrl,
    required String token,
  }) async {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleanBase.isEmpty) {
      throw const AuthException('API Base URL is not configured.');
    }

    final options = Options(
      headers: {
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );

    DioException? lastDioException;

    final lowerBase = cleanBase.toLowerCase();
    final pathsToTry = lowerBase.endsWith('/profile') || lowerBase.endsWith('/profile/')
        ? ['']
        : _profilePaths;

    for (final path in pathsToTry) {
      final targetUrl = '$cleanBase$path';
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
      } on DioException catch (e) {
        lastDioException = e;
        if (e.response?.statusCode == 404 && pathsToTry.length > 1) {
          continue;
        }
        throw _handleDioException(e);
      }
    }

    if (lastDioException != null) {
      throw _handleDioException(lastDioException);
    }

    throw const AuthException('Could not fetch cameraman profile.');
  }

  /// Updates Cameraman profile details
  Future<CameramanProfile> updateProfile(
    Map<String, dynamic> updateFields, {
    required String baseUrl,
    required String token,
  }) async {
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleanBase.isEmpty) {
      throw const AuthException('API Base URL is not configured.');
    }

    final options = Options(
      headers: {
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );

    DioException? lastDioException;

    final lowerBase = cleanBase.toLowerCase();
    final pathsToTry = lowerBase.endsWith('/profile') || lowerBase.endsWith('/profile/')
        ? ['']
        : _profilePaths;

    for (final path in pathsToTry) {
      final targetUrl = '$cleanBase$path';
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
      } on DioException catch (e) {
        lastDioException = e;
        if (e.response?.statusCode == 404 && pathsToTry.length > 1) {
          continue;
        }
        throw _handleDioException(e);
      }
    }

    if (lastDioException != null) {
      throw _handleDioException(lastDioException);
    }

    throw const AuthException('Could not update cameraman profile.');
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
