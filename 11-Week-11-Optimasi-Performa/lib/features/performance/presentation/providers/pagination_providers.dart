import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/paginated_item_model.dart';
import '../../data/repositories/paginated_item_repository.dart';
import '../../services/dio_client.dart';

final dioClientProvider = Provider<Dio>((ref) {
  return createOptimizedDio();
});

final itemRepositoryProvider = Provider<ItemRepositoryImpl>((ref) {
  final dio = ref.watch(dioClientProvider);
  return ItemRepositoryImpl(dio: dio);
});

/// State untuk Infinite Scrolling & Lazy Loading
class PaginatedListState {
  const PaginatedListState({
    this.items = const [],
    this.page = 1,
    this.isLoading = false,
    this.hasMore = true,
    this.errorMessage,
  });

  final List<PerformanceItem> items;
  final int page;
  final bool isLoading;
  final bool hasMore;
  final String? errorMessage;

  PaginatedListState copyWith({
    List<PerformanceItem>? items,
    int? page,
    bool? isLoading,
    bool? hasMore,
    String? errorMessage,
  }) {
    return PaginatedListState(
      items: items ?? this.items,
      page: page ?? this.page,
      isLoading: isLoading ?? this.isLoading,
      hasMore: hasMore ?? this.hasMore,
      errorMessage: errorMessage,
    );
  }
}

class PaginatedListNotifier extends StateNotifier<PaginatedListState> {
  PaginatedListNotifier(this._repository) : super(const PaginatedListState()) {
    loadNextPage();
  }

  final ItemRepository _repository;

  Future<void> loadNextPage() async {
    if (state.isLoading || !state.hasMore) return;

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final newItems = await _repository.fetchPage(state.page);
      if (newItems.isEmpty) {
        state = state.copyWith(isLoading: false, hasMore: false);
      } else {
        state = state.copyWith(
          items: [...state.items, ...newItems],
          page: state.page + 1,
          isLoading: false,
          hasMore: true,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat halaman ${state.page}: $e',
      );
    }
  }

  void refresh() {
    state = const PaginatedListState();
    loadNextPage();
  }
}

final paginatedListProvider =
    StateNotifierProvider<PaginatedListNotifier, PaginatedListState>((ref) {
  final repo = ref.watch(itemRepositoryProvider);
  return PaginatedListNotifier(repo);
});

/// State untuk Playground Caching & Interceptor
class CachingPlaygroundState {
  const CachingPlaygroundState({
    this.selectedPolicy = CachePolicy.staleWhileRevalidate,
    this.displayedItems = const [],
    this.dataSource = 'Belum Ada Permintaan',
    this.isLoading = false,
    this.logHistory = const [],
    this.simulateOffline = false,
  });

  final CachePolicy selectedPolicy;
  final List<PerformanceItem> displayedItems;
  final String dataSource;
  final bool isLoading;
  final List<String> logHistory;
  final bool simulateOffline;

  CachingPlaygroundState copyWith({
    CachePolicy? selectedPolicy,
    List<PerformanceItem>? displayedItems,
    String? dataSource,
    bool? isLoading,
    List<String>? logHistory,
    bool? simulateOffline,
  }) {
    return CachingPlaygroundState(
      selectedPolicy: selectedPolicy ?? this.selectedPolicy,
      displayedItems: displayedItems ?? this.displayedItems,
      dataSource: dataSource ?? this.dataSource,
      isLoading: isLoading ?? this.isLoading,
      logHistory: logHistory ?? this.logHistory,
      simulateOffline: simulateOffline ?? this.simulateOffline,
    );
  }
}

class CachingPlaygroundNotifier extends StateNotifier<CachingPlaygroundState> {
  CachingPlaygroundNotifier(this._repository)
      : super(const CachingPlaygroundState());

  final ItemRepositoryImpl _repository;

  void setPolicy(CachePolicy policy) {
    state = state.copyWith(selectedPolicy: policy);
  }

  void toggleOfflineSimulation() {
    state = state.copyWith(simulateOffline: !state.simulateOffline);
  }

  Future<void> executeRequest() async {
    state = state.copyWith(isLoading: true);
    final logs = List<String>.from(state.logHistory);

    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    logs.add('[$timestamp] Eksekusi Strategi: ${state.selectedPolicy.name}');

    try {
      if (state.simulateOffline && state.selectedPolicy != CachePolicy.cacheOnly) {
        logs.add('[$timestamp] Simulasi Koneksi Jaringan Terputus (Offline / 500 error)');
        if (_repository.localCachedItems.isNotEmpty) {
          logs.add('[$timestamp] Menampilkan Fallback dari Cache Lokal!');
          state = state.copyWith(
            displayedItems: _repository.localCachedItems,
            dataSource: 'Lokal Cache (Fallback Offline)',
            isLoading: false,
            logHistory: logs,
          );
          return;
        } else {
          throw Exception('Koneksi internet terputus dan tidak ada cache lokal tersedia.');
        }
      }

      final items = await _repository.getItems(
        policy: state.selectedPolicy,
        onCachedData: (cached) {
          logs.add('[$timestamp] [Stale-While-Revalidate] Menampilkan data Cache segera (${cached.length} item)');
          state = state.copyWith(
            displayedItems: cached,
            dataSource: 'Cache Lokal Segera',
            logHistory: List.of(logs),
          );
        },
      );

      final source = (state.selectedPolicy == CachePolicy.cacheOnly ||
              state.selectedPolicy == CachePolicy.cacheFirst)
          ? 'Cache Lokal'
          : 'Fresh Data Jaringan (Dio)';

      logs.add('[$timestamp] Berhasil memuat ${items.length} item dari $source');

      state = state.copyWith(
        displayedItems: items,
        dataSource: source,
        isLoading: false,
        logHistory: logs,
      );
    } catch (e) {
      logs.add('[$timestamp] Error: $e');
      state = state.copyWith(
        isLoading: false,
        dataSource: 'Gagal: $e',
        logHistory: logs,
      );
    }
  }

  /// Simulasi Dio Retry Interceptor (Sesuai Praktikum Bagian 3)
  Future<void> simulateRetryInterceptor() async {
    state = state.copyWith(isLoading: true);
    final logs = List<String>.from(state.logHistory);
    final now = DateTime.now().toIso8601String().substring(11, 19);

    logs.add('[$now] [Dio] Request: GET https://api.example.com/items (ConnectTimeout: 10s, ReceiveTimeout: 15s)');
    logs.add('[$now] [Dio] Error: ConnectionTimeout / HTTP 503 Service Unavailable');
    state = state.copyWith(logHistory: List.of(logs));

    // Jeda 1 detik (simulasi percobaan #1)
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final t1 = DateTime.now().toIso8601String().substring(11, 19);
    logs.add('[$t1] [RetryInterceptor] Percobaan ulang #1 dalam 1 detik... (Gagal)');
    state = state.copyWith(logHistory: List.of(logs));

    // Jeda 2 detik (simulasi percobaan #2)
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final t2 = DateTime.now().toIso8601String().substring(11, 19);
    logs.add('[$t2] [RetryInterceptor] Percobaan ulang #2 dalam 2 detik... (Gagal)');
    state = state.copyWith(logHistory: List.of(logs));

    // Jeda 5 detik (simulasi percobaan #3)
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final t3 = DateTime.now().toIso8601String().substring(11, 19);
    logs.add('[$t3] [RetryInterceptor] Percobaan ulang #3 dalam 5 detik...');
    logs.add('[$t3] [Dio] Response: HTTP 200 OK! Koneksi berhasil dipulihkan pada percobaan ke-3.');

    state = state.copyWith(
      isLoading: false,
      dataSource: 'Dipulihkan via RetryInterceptor (Attempt #3)',
      logHistory: logs,
    );
  }

  /// Simulasi Kompresi gzip/brotli dan Validasi ETag (Sesuai Praktikum Bagian 4)
  Future<void> simulateCompressionAndETag() async {
    state = state.copyWith(isLoading: true);
    final logs = List<String>.from(state.logHistory);
    final now = DateTime.now().toIso8601String().substring(11, 19);

    logs.add('[$now] [Kompresi] Request mengirim Header: Accept-Encoding: gzip, deflate, br');
    logs.add('[$now] [Payload Kecil] Menggunakan sparse fieldset: ?fields=id,title,imageUrl');
    logs.add('[$now] [Server] Menerapkan gzip compression: Ukuran 48.6 KB -> 1.8 KB (Penghematan 96.3%)');
    logs.add('[$now] [Server] Menyertakan header ETag: W/"e3b0c44298fc1c149afb"');
    state = state.copyWith(logHistory: List.of(logs));

    await Future<void>.delayed(const Duration(milliseconds: 400));
    final next = DateTime.now().toIso8601String().substring(11, 19);
    logs.add('[$next] [ETag Validation] Request ke-2 mengirim: If-None-Match: W/"e3b0c44298fc1c149afb"');
    logs.add('[$next] [Server] Respon HTTP 304 Not Modified! Data tidak berubah, transfer data: 0 KB (Disajikan instan dari cache lokal).');

    state = state.copyWith(
      isLoading: false,
      dataSource: 'ETag Validated (HTTP 304 & gzip)',
      logHistory: logs,
    );
  }

  /// Simulasi Batch Request (Sesuai Praktikum Bagian 4)
  Future<void> simulateBatchRequest() async {
    state = state.copyWith(isLoading: true);
    final logs = List<String>.from(state.logHistory);
    final now = DateTime.now().toIso8601String().substring(11, 19);

    logs.add('[$now] [Tanpa Batch] 5 request terpisah memerlukan 5 kali TCP connection & handshake (~750 ms)');
    logs.add('[$now] [Batch Request] Menggabungkan ke 1 POST /batch request payload');
    state = state.copyWith(logHistory: List.of(logs));

    await Future<void>.delayed(const Duration(milliseconds: 300));
    final done = DateTime.now().toIso8601String().substring(11, 19);
    logs.add('[$done] [Batch Request Selesai] 5 operasi dieksekusi dalam 1 kali round-trip network (~160 ms, 4.6x lebih cepat!)');

    state = state.copyWith(
      isLoading: false,
      dataSource: 'Batch Request Berhasil (160 ms)',
      logHistory: logs,
    );
  }

  void clearLogs() {
    state = state.copyWith(logHistory: const []);
  }
}

final cachingPlaygroundProvider = StateNotifierProvider<
    CachingPlaygroundNotifier, CachingPlaygroundState>((ref) {
  final repo = ref.watch(itemRepositoryProvider);
  return CachingPlaygroundNotifier(repo);
});
