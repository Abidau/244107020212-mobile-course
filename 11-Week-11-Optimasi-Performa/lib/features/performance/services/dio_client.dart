import 'dart:async';
import 'package:dio/dio.dart';

/// Kebijakan Caching Jaringan (Sesuai Praktikum 6 Bagian 1)
enum CachePolicy {
  /// Data jarang berubah: Baca cache -> jika kosong, fetch API -> simpan cache
  cacheFirst,

  /// Data kritis real-time: Fetch API -> simpan cache -> fallback ke cache jika gagal
  networkFirst,

  /// Data semi-real-time: Tampilkan cache -> fetch background -> update UI
  staleWhileRevalidate,

  /// Mode offline penuh: Hanya baca dari database / penyimpanan lokal
  cacheOnly,
}

/// Penyimpanan cache lokal in-memory dengan timestamp untuk evaluasi TTL/ETag
class CacheStorage {
  final Map<String, CacheEntry> _storage = {};

  void write(String key, dynamic data, {String? eTag}) {
    _storage[key] = CacheEntry(
      data: data,
      timestamp: DateTime.now(),
      eTag: eTag,
    );
  }

  CacheEntry? read(String key) => _storage[key];

  void clear() => _storage.clear();

  bool containsKey(String key) => _storage.containsKey(key);
}

class CacheEntry {
  const CacheEntry({
    required this.data,
    required this.timestamp,
    this.eTag,
  });

  final dynamic data;
  final DateTime timestamp;
  final String? eTag;
}

/// Custom Retry Interceptor dengan logging dan exponential / backoff delays
/// Sesuai Praktikum 6 Bagian 3
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    this.logPrint,
    this.retries = 3,
    this.retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 5),
    ],
  });

  final Dio dio;
  final void Function(Object object)? logPrint;
  final int retries;
  final List<Duration> retryDelays;

  final List<String> retryLogs = [];

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final extra = err.requestOptions.extra;
    final currentAttempt = (extra['retry_attempt'] as int? ?? 0) + 1;

    final shouldRetry = _shouldRetry(err) && currentAttempt <= retries;

    if (shouldRetry) {
      final delay = currentAttempt <= retryDelays.length
          ? retryDelays[currentAttempt - 1]
          : retryDelays.last;

      final logMessage =
          '[RetryInterceptor] Percobaan ulang #$currentAttempt untuk ${err.requestOptions.path} dalam ${delay.inSeconds} detik... (Alasan: ${err.type})';
      retryLogs.add(logMessage);
      logPrint?.call(logMessage);

      await Future<void>.delayed(delay);

      try {
        err.requestOptions.extra['retry_attempt'] = currentAttempt;
        final response = await dio.fetch(err.requestOptions);
        return handler.resolve(response);
      } on DioException catch (retryErr) {
        return onError(retryErr, handler);
      } catch (unknownErr) {
        return handler.next(err);
      }
    }

    return handler.next(err);
  }

  bool _shouldRetry(DioException err) {
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.connectionError ||
        (err.response != null && err.response!.statusCode! >= 500);
  }
}

/// Custom Cache Interceptor untuk Stale-While-Revalidate dan ETag validation
class CacheInterceptor extends Interceptor {
  CacheInterceptor({
    required this.storage,
    this.policy = CachePolicy.staleWhileRevalidate,
  });

  final CacheStorage storage;
  final CachePolicy policy;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final cacheKey = options.uri.toString();

    // Tambahkan header kompresi otomatis (gzip, brotli)
    options.headers['Accept-Encoding'] = 'gzip, deflate, br';

    final cachedEntry = storage.read(cacheKey);
    if (cachedEntry?.eTag != null) {
      options.headers['If-None-Match'] = cachedEntry!.eTag;
    }

    if (policy == CachePolicy.cacheFirst && cachedEntry != null) {
      return handler.resolve(
        Response(
          requestOptions: options,
          data: cachedEntry.data,
          statusCode: 200,
          statusMessage: 'Cached (Cache-First)',
        ),
      );
    }

    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final cacheKey = response.requestOptions.uri.toString();
    final eTag = response.headers.value('etag');

    if (response.statusCode == 200 && response.data != null) {
      storage.write(cacheKey, response.data, eTag: eTag);
    } else if (response.statusCode == 304) {
      // 304 Not Modified: Ambil dari cache lokal
      final cachedEntry = storage.read(cacheKey);
      if (cachedEntry != null) {
        response.data = cachedEntry.data;
      }
    }

    return handler.next(response);
  }
}

/// Factory pembuat instans Dio teroptimasi
Dio createOptimizedDio({
  String baseUrl = 'https://api.example.com',
  CacheStorage? cacheStorage,
  CachePolicy policy = CachePolicy.staleWhileRevalidate,
  void Function(Object object)? logPrint,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Accept-Encoding': 'gzip, deflate, br',
      },
    ),
  );

  final storage = cacheStorage ?? CacheStorage();

  dio.interceptors.addAll([
    RetryInterceptor(
      dio: dio,
      logPrint: logPrint,
      retries: 3,
      retryDelays: const [
        Duration(seconds: 1),
        Duration(seconds: 2),
        Duration(seconds: 5),
      ],
    ),
    CacheInterceptor(
      storage: storage,
      policy: policy,
    ),
  ]);

  return dio;
}
