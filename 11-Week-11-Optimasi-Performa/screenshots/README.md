# Dokumentasi Bukti Mesin & Tangkapan Layar (Screenshots)

Folder ini memuat bukti eksekusi analisis kode otomatis, hasil uji unit & widget, serta skenario pengujian antarmuka aplikasi Minggu 11: Optimasi Performa.

## Berkas Log Pengujian Mesin

1. **[`01_flutter_analyze_log.txt`](01_flutter_analyze_log.txt)**  
   Bukti luaran terminal `flutter analyze` yang menunjukkan **No issues found!** (analisis statis bersih tanpa *warning* atau *lint error*).

2. **[`02_flutter_test_log.txt`](02_flutter_test_log.txt)**  
   Bukti eksekusi **56 pengujian otomatis (All tests passed!)** yang mencakup:
   - Pengujian unit `OptimizationMetricsNotifier` dan `Riverpod .select()` fine-grained reactivity.
   - Pengujian unit `ItemRepository` (Pagination `fetchPage`, Stale-While-Revalidate caching, Cache-First, Cache-Only fallback, dan Dio Interceptors).
   - Pengujian widget `OptimizationShowcasePage` (Tab 1: Profiling DevTools, Tab 2: 5 Teknik Optimasi Rebuild).
   - Pengujian widget `PaginatedListView` (Infinite scroll, item render, placeholder shimmer & memCache image).
   - Pengujian widget `NetworkCachingShowcaseWidget` (Pemilihan strategi caching, simulasi offline fallback, logging terminal interaktif).
   - Pengujian regresi integrasi Clean Architecture, use cases, notes search, and multimodal/chat.

## Skenario Visual Antarmuka

| No | Skenario Pengujian | Deskripsi Antarmuka |
|:--:|:---|:---|
| 1 | **Profiling CPU & Flame Chart** | Menampilkan visualisasi Flame Chart per frame untuk mendeteksi frame merah (jank > 32ms) vs frame hijau (< 16ms, 60 FPS). Disertai simulasi komputasi berat di UI Thread vs compute isolate. |
| 2 | **Profiling Memori & Heap Snapshot** | Menampilkan simulasi alokasi heap Dart (50.000 objek buffer) dan pelepasan buffer untuk memverifikasi garbage collection dan deteksi memory leak. |
| 3 | **Teknik A: const Constructor** | Perbandingan widget child non-const yang terus ter-rebuild saat parent memanggil setState vs widget const yang kanonikal di memori dan tidak pernah rebuild ulang (counter tetap 1). |
| 4 | **Teknik B: Ekstraksi Class Widget** | Memisahkan item list atau layout besar menjadi StatelessWidget terisolasi yang menerima parameter eksplisit. |
| 5 | **Teknik C: RepaintBoundary** | Mengisolasi fase repainting widget animasi atau card catatan ke render layer mandiri sehingga tidak memicu repainting pada widget di sekitarnya. |
| 6 | **Teknik D: Riverpod .select()** | Mendengarkan perubahan state secara spesifik (`ref.watch(provider.select((s) => s.counter))`); perubahan atribut lain tidak memicu rebuild komponen UI yang tidak berkepentingan. |
| 7 | **Teknik E: Tear-Off Callbacks** | Menggunakan referensi method / tear-off (`onPressed: _handleSubmit`) alih-alih anonymous closure (`onPressed: () => ...`) untuk mencegah alokasi objek Closure baru di heap pada setiap frame build. |
| 8 | **Lazy Loading & Infinite Scroll** | `ListView.builder` hanya me-render item di viewport dan memuat halaman berikutnya secara otomatis saat scroll mencapai threshold 200px sebelum batas bawah. |
| 9 | **Optimasi Gambar (memCache & Disk)** | Pemuatan gambar efisien menggunakan `cached_network_image`, `memCacheWidth: 300`, `memCacheHeight: 200`, dan placeholder shimmer/loading untuk mencegah konsumsi memori berlebih. |
| 10 | **Strategi Caching & Dio Interceptor** | Demonstrasi interaktif Stale-While-Revalidate, Cache-First, Network-First, dan Cache-Only beserta simulasi offline fallback dan Retry Interceptor dengan jeda backoff [1s, 2s, 5s]. |
