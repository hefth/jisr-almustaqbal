import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/token_storage.dart';

class ApiClient {
  ApiClient({required this.baseUrl, required this.tokens})
      : dio = Dio(BaseOptions(baseUrl: baseUrl));

  final String baseUrl;
  final TokenStorage tokens;
  final Dio dio;

  bool _refreshing = false;
  final List<void Function()> _queue = [];

  Future<void> init() async {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final access = await tokens.getAccessToken();
        if (access != null && access.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $access';
        }
        return handler.next(options);
      },
      onError: (e, handler) async {
        final status = e.response?.statusCode;
        final isRefreshCall = e.requestOptions.path.contains('/auth/refresh');
        if (status != 401 || isRefreshCall) {
          return handler.next(e);
        }

        try {
          final retryResponse = await _refreshAndRetry(e);
          return handler.resolve(retryResponse);
        } catch (_) {
          await tokens.clear();
          return handler.next(e);
        }
      },
    ));
  }

  Future<Response<dynamic>> _refreshAndRetry(DioException e) async {
    if (_refreshing) {
      final c = Completer<void>();
      _queue.add(() => c.complete());
      await c.future;
    } else {
      _refreshing = true;
      try {
        final refresh = await tokens.getRefreshToken();
        if (refresh == null || refresh.isEmpty) {
          throw Exception('No refresh token');
        }

        final tmp = Dio(BaseOptions(baseUrl: baseUrl));
        final r = await tmp.post('/auth/refresh', data: {'refreshToken': refresh});
        final newAccess = r.data['accessToken'] as String;
        final newRefresh = r.data['refreshToken'] as String;
        await tokens.setTokens(accessToken: newAccess, refreshToken: newRefresh);
      } finally {
        _refreshing = false;
        for (final f in _queue) f();
        _queue.clear();
      }
    }

    final opts = e.requestOptions;
    final access = await tokens.getAccessToken();
    if (access != null && access.isNotEmpty) {
      opts.headers['Authorization'] = 'Bearer $access';
    }
    return dio.fetch(opts);
  }
}
