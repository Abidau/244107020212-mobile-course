import 'dart:async';
import 'package:dio/dio.dart';

import '../models/paginated_item_model.dart';
import '../../services/dio_client.dart';

/// Repository untuk demonstrasi Pagination, Lazy Loading, dan Caching
abstract class ItemRepository {
  Future<List<PerformanceItem>> fetchPage(int page, {int limit = 10});
  Future<List<PerformanceItem>> getItems({
    CachePolicy policy = CachePolicy.staleWhileRevalidate,
    void Function(List<PerformanceItem> cached)? onCachedData,
  });
}

class ItemRepositoryImpl implements ItemRepository {
  ItemRepositoryImpl({
    required this.dio,
    CacheStorage? cacheStorage,
    this.simulateNetwork = true,
  }) : _cacheStorage = cacheStorage ?? CacheStorage();

  final Dio dio;
  final CacheStorage _cacheStorage;
  final bool simulateNetwork;

  // Local in-memory box yang merepresentasikan SQLite / Hive
  final List<PerformanceItem> _localBox = [];

  // Total item di remote mock server
  static const int _totalMockItems = 45;

  List<PerformanceItem> get localCachedItems => List.unmodifiable(_localBox);

  @override
  Future<List<PerformanceItem>> fetchPage(int page, {int limit = 10}) async {
    // Simulasi latensi jaringan yang realistis (300 ms)
    if (simulateNetwork) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    final startIndex = (page - 1) * limit;
    if (startIndex >= _totalMockItems) {
      return [];
    }

    final endIndex = (startIndex + limit).clamp(0, _totalMockItems);
    final List<PerformanceItem> pageItems = [];

    for (var i = startIndex; i < endIndex; i++) {
      final id = i + 1;
      pageItems.add(
        PerformanceItem(
          id: id,
          title: 'Produk Teroptimasi #$id',
          description:
              'Deskripsi performa item #$id dengan lazy loading viewport dan decoding cache.',
          imageUrl: 'https://picsum.photos/seed/$id/300/200',
          category: (id % 2 == 0) ? 'Mobile Hardware' : 'Flutter Framework',
          updatedAt: DateTime.now().subtract(Duration(minutes: id * 5)),
        ),
      );
    }

    return pageItems;
  }

  /// Implementasi Repository dengan Cache (Stale-While-Revalidate)
  /// Sesuai Praktikum 6 Bagian 2
  @override
  Future<List<PerformanceItem>> getItems({
    CachePolicy policy = CachePolicy.staleWhileRevalidate,
    void Function(List<PerformanceItem> cached)? onCachedData,
  }) async {
    // 1. Tampilkan cache segera jika ada
    if (_localBox.isNotEmpty) {
      onCachedData?.call(List.of(_localBox));
      if (policy == CachePolicy.cacheFirst || policy == CachePolicy.cacheOnly) {
        return List.of(_localBox);
      }
    } else if (policy == CachePolicy.cacheOnly) {
      return [];
    }

    // 2. Fetch fresh data di background via Dio
    try {
      if (simulateNetwork) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }

      // Generate 15 item fresh data
      final List<PerformanceItem> fresh = List.generate(
        15,
        (i) => PerformanceItem(
          id: i + 1,
          title: 'Item Segar (Fresh Network) #${i + 1}',
          description: 'Data segar diambil dari endpoint jaringan via Dio.',
          imageUrl: 'https://picsum.photos/seed/${i + 100}/300/200',
          category: 'Real-time Feed',
          updatedAt: DateTime.now(),
        ),
      );

      // 3. Update local cache (clear & addAll)
      _localBox.clear();
      _localBox.addAll(fresh);

      // Simpan ke CacheStorage Dio juga
      _cacheStorage.write(
        'items_cache_key',
        fresh.map((e) => e.toJson()).toList(),
        eTag: 'W/"hash_${DateTime.now().millisecondsSinceEpoch}"',
      );

      return fresh;
    } catch (e) {
      // Jika error dan tidak ada cache, lempar error
      if (_localBox.isEmpty) {
        rethrow;
      }
      // Return cache sebagai fallback
      return List.of(_localBox);
    }
  }

  void seedLocalCache(List<PerformanceItem> items) {
    _localBox.clear();
    _localBox.addAll(items);
  }

  void clearLocalCache() {
    _localBox.clear();
    _cacheStorage.clear();
  }
}
