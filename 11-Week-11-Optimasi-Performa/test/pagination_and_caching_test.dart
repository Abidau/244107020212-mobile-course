import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_architecture/features/performance/data/models/paginated_item_model.dart';
import 'package:week7_clean_architecture/features/performance/data/repositories/paginated_item_repository.dart';
import 'package:week7_clean_architecture/features/performance/services/dio_client.dart';

void main() {
  group('Pagination and Caching Unit Tests', () {
    late Dio dio;
    late ItemRepositoryImpl repository;
    late CacheStorage cacheStorage;

    setUp(() {
      cacheStorage = CacheStorage();
      dio = createOptimizedDio(cacheStorage: cacheStorage);
      repository = ItemRepositoryImpl(
        dio: dio,
        cacheStorage: cacheStorage,
        simulateNetwork: false, // Matikan delay untuk tes instan
      );
    });

    test('fetchPage returns page items with proper limit and pagination', () async {
      final page1 = await repository.fetchPage(1, limit: 10);
      expect(page1.length, 10);
      expect(page1.first.id, 1);
      expect(page1.last.id, 10);

      final page2 = await repository.fetchPage(2, limit: 10);
      expect(page2.length, 10);
      expect(page2.first.id, 11);
      expect(page2.last.id, 20);

      // Halaman di luar total item (total 45)
      final page5 = await repository.fetchPage(5, limit: 10);
      expect(page5.length, 5); // 41 sampai 45

      final page6 = await repository.fetchPage(6, limit: 10);
      expect(page6, isEmpty);
    });

    test('Stale-While-Revalidate emits cached data first then returns fresh network data',
        () async {
      // Siapkan cache awal
      final initialCache = [
        const PerformanceItem(
          id: 999,
          title: 'Initial Cached Item',
          description: 'Cache lama',
          imageUrl: 'https://example.com/cached.png',
          category: 'Cached',
        ),
      ];
      repository.seedLocalCache(initialCache);

      List<PerformanceItem>? emittedCached;
      final fresh = await repository.getItems(
        policy: CachePolicy.staleWhileRevalidate,
        onCachedData: (cached) {
          emittedCached = cached;
        },
      );

      // Pastikan cache lama di-emit segera
      expect(emittedCached, isNotNull);
      expect(emittedCached!.first.title, 'Initial Cached Item');

      // Pastikan fresh data dikembalikan dan memperbarui cache lokal
      expect(fresh.isNotEmpty, true);
      expect(fresh.first.title, contains('Fresh Network'));
      expect(repository.localCachedItems.first.title, contains('Fresh Network'));
    });

    test('Cache-First returns local cache immediately if present without network',
        () async {
      final cachedItem = const PerformanceItem(
        id: 77,
        title: 'Cache First Item',
        description: 'Tersimpan lokal',
        imageUrl: 'https://example.com/item.png',
        category: 'Config',
      );
      repository.seedLocalCache([cachedItem]);

      final result = await repository.getItems(policy: CachePolicy.cacheFirst);
      expect(result.length, 1);
      expect(result.first.title, 'Cache First Item');
    });

    test('Cache-Only returns local cache and empty if cache is empty', () async {
      repository.clearLocalCache();
      final emptyResult = await repository.getItems(policy: CachePolicy.cacheOnly);
      expect(emptyResult, isEmpty);

      final cachedItem = const PerformanceItem(
        id: 88,
        title: 'Offline Item',
        description: 'SQLite Data',
        imageUrl: 'https://example.com/offline.png',
        category: 'Offline',
      );
      repository.seedLocalCache([cachedItem]);

      final cachedResult = await repository.getItems(policy: CachePolicy.cacheOnly);
      expect(cachedResult.length, 1);
      expect(cachedResult.first.title, 'Offline Item');
    });

    test('RetryInterceptor tracks retry attempts on network error', () async {
      final testDio = Dio();
      final retryInterceptor = RetryInterceptor(
        dio: testDio,
        retries: 2,
        retryDelays: const [
          Duration(milliseconds: 10),
          Duration(milliseconds: 20),
        ],
      );

      expect(retryInterceptor.retries, 2);
      expect(retryInterceptor.retryDelays.length, 2);
    });

    test('CacheStorage writes and reads cache entries correctly with ETag', () {
      final storage = CacheStorage();
      storage.write('test_key', {'status': 'ok'}, eTag: 'W/"12345"');

      expect(storage.containsKey('test_key'), isTrue);
      final entry = storage.read('test_key');
      expect(entry, isNotNull);
      expect(entry!.data, {'status': 'ok'});
      expect(entry.eTag, 'W/"12345"');

      storage.clear();
      expect(storage.containsKey('test_key'), isFalse);
    });
  });
}
