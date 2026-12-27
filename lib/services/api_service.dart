import 'dart:developer';
import 'dart:io';
import 'package:dio/dio.dart';
import '../app/api_list.dart';

class ApiService {
  late final Dio _dio;

  /// Callback when a request returns unauthenticated status code (e.g. 433, 401)
  static Function()? onUnauthorized;

  /// Optional dynamic token provider callback (e.g. () => settings.token)
  String? Function()? tokenProvider;

  String? _currentToken;

  ApiService({
    Dio? dio,
    this.tokenProvider,
    String? baseUrl,
  }) {
    final effectiveBaseUrl = (baseUrl != null && baseUrl.trim().isNotEmpty)
        ? baseUrl.trim()
        : ApiList.baseUrl;
    final cleanBase = effectiveBaseUrl.replaceAll(RegExp(r'/+$'), '');

    _dio = dio ??
        Dio(
          BaseOptions(
            baseUrl: cleanBase,
            connectTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 60),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        );

    // 🔐 Attach token automatically & handle unauthenticated status codes (e.g., 433, 401)
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final tokens = token;
          if (tokens != null && tokens.toString().trim().isNotEmpty) {
            final cleanToken = tokens.toString().trim();
            final authHeader = cleanToken.toLowerCase().startsWith('bearer ')
                ? cleanToken
                : 'Bearer $cleanToken';
            options.headers['Authorization'] = authHeader;
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          if (e.response?.statusCode == 433 || e.response?.statusCode == 401) {
            onUnauthorized?.call();
          }
          return handler.next(e);
        },
      ),
    );

    // 🪵 Logging (debug only)
    _dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
      ),
    );
  }

  /// Exposes underlying Dio instance
  Dio get dio => _dio;

  /// Sets a static token string directly
  set token(String? value) {
    _currentToken = value;
  }

  /// Gets the currently resolved token string (if any)
  String? get token => tokenProvider?.call() ?? _currentToken;

  Future<dynamic> _performRequest(
    Future<Response> Function() request,
  ) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ==============================
  // 📡 GET
  // ==============================
  Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _performRequest(
      () => _dio.get(
        endpoint,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  // ==============================
  // 📡 POST
  // ==============================
  Future<dynamic> post(
    String endpoint, {
    dynamic data,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _performRequest(
      () => _dio.post(
        endpoint,
        data: data,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  // ==============================
  // 📡 PUT
  // ==============================
  Future<dynamic> put(
    String endpoint, {
    dynamic data,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _performRequest(
      () => _dio.put(
        endpoint,
        data: data,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  // ==============================
  // 📡 PATCH
  // ==============================
  Future<dynamic> patch(
    String endpoint, {
    dynamic data,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _performRequest(
      () => _dio.patch(
        endpoint,
        data: data,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  // ==============================
  // 📡 DELETE
  // ==============================
  Future<dynamic> delete(
    String endpoint, {
    dynamic data,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _performRequest(
      () => _dio.delete(
        endpoint,
        data: data,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  // ==============================
  // 📤 UPLOAD (FILE / MULTIPLE FILES)
  // ==============================
  Future<dynamic> upload(
    String endpoint, {
    Map<String, dynamic>? fields,
    File? singleFile,
    List<File>? multipleFiles,
    String fileKey = 'file',
    Options? options,
    CancelToken? cancelToken,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final Map<String, dynamic> formDataMap = Map<String, dynamic>.from(fields ?? {});

    // single file
    if (singleFile != null) {
      formDataMap[fileKey] = await MultipartFile.fromFile(
        singleFile.path,
        filename: singleFile.path.split(Platform.pathSeparator).last,
      );
    }

    // multiple files
    if (multipleFiles != null && multipleFiles.isNotEmpty) {
      formDataMap[fileKey] = await Future.wait(
        multipleFiles.map(
          (file) => MultipartFile.fromFile(
            file.path,
            filename: file.path.split(Platform.pathSeparator).last,
          ),
        ),
      );
    }

    final formData = FormData.fromMap(formDataMap);

    return _performRequest(
      () => _dio.post(
        endpoint,
        data: formData,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress ??
            (sent, total) {
              if (total > 0) {
                final progress = (sent / total * 100).toStringAsFixed(0);
                log('Upload Progress: $progress%');
              }
            },
      ),
    );
  }

  // ==============================
  // ❌ ERROR HANDLING
  // ==============================
  String _handleError(DioException e) {
    final statusCode = e.response?.statusCode;
    final data = e.response?.data;

    if (statusCode == 433) {
      return '433: Session expired or unauthenticated';
    }

    if (data is Map) {
      if (data['message'] != null) return data['message'].toString();
      if (data['detail'] != null) return data['detail'].toString();
      if (data['error'] != null) return data['error'].toString();
      if (data['errors'] != null) {
        if (data['errors'] is Map) {
          final firstError = (data['errors'] as Map).values.first;
          if (firstError is List && firstError.isNotEmpty) {
            return firstError.first.toString();
          }
          return firstError.toString();
        }
      }
    }

    if (statusCode != null) {
      return 'Error $statusCode';
    }

    return e.message ?? 'Something went wrong';
  }
}
