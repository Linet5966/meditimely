import 'package:dio/dio.dart';
import '../config/app_config.dart';

typedef JwtTokenProvider = Future<String?> Function();

/// Authenticated HTTP client for calling n8n webhooks with a Clerk JWT.
class ApiClient {
  ApiClient({
    required JwtTokenProvider tokenProvider,
    Dio? dio,
  })  : _tokenProvider = tokenProvider,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.n8nBaseUrl,
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 20),
                headers: {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final jwt = await _tokenProvider();
          if (jwt != null && jwt.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $jwt';
          }
          handler.next(options);
        },
      ),
    );
  }

  final JwtTokenProvider _tokenProvider;
  final Dio _dio;

  Future<Map<String, dynamic>> postWebhook(
    String path,
    Map<String, dynamic> body,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(path, data: body);
    return response.data ?? <String, dynamic>{};
  }
}
