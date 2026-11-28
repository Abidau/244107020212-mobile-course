# Laporan Praktikum Minggu 11: Optimasi Performa (Performance Optimization)

| Parameter | Data Mahasiswa |
|:---|:---|
| **Mata Kuliah** | Pemrograman Mobile |
| **NIM** | 244107020212 |
| **Nama** | Naufal Abid Aurizky |
| **Kelas** | TI - 3G |
| **Topik Praktikum** | Minggu 11: Optimasi Performa (DevTools Profiling, Widget Rebuild Minimization, Lazy Loading, Pagination, Optimasi Gambar, & Caching Jaringan) |
| **Repositori / Direktori** | `11-Week-11-Optimasi-Performa` |

---

## 1. Pendahuluan & Tujuan Pembelajaran

Praktikum Minggu 11 berfokus pada **Optimasi Performa (*Performance Optimization*)** pada aplikasi mobile Flutter. Dalam siklus hidup rekayasa aplikasi mobile profesional, efisiensi konsumsi memori, kestabilan *frame rate* (menghindari *jank* atau frame drop di atas 16 ms / 32 ms), minimalisasi kalkulasi ulang rendering, pemuatan data bertahap (*lazy loading & pagination*), serta strategi *caching* jaringan adalah pilar utama untuk menghadirkan aplikasi yang responsif dan hemat sumber daya baterai/kuota.

### Tujuan Pembelajaran:
1. Memahami alur kerja profiling performa aplikasi menggunakan **Flutter DevTools** pada mode `--profile`.
2. Menganalisis alokasi waktu eksekusi CPU melalui **Tab Performance** (Flame Chart, Timeline Events, Frame Chart, UI Thread, dan Raster Thread).
3. Menganalisis alokasi dan siklus hidup memori melalui **Tab Memory** (Heap Size, Used/External Memory, Garbage Collection events, Heap Snapshot, dan Leak Detection).
4. Mengidentifikasi **5 penyebab utama rebuild berlebih** pada widget pohon Flutter.
5. Mengimplementasikan **5 teknik optimasi rebuild widget**:
   - Penggunaan `const` Constructor kanonikal.
   - Ekstraksi widget ke `StatelessWidget` terpisah.
   - Isolasi repainting menggunakan `RepaintBoundary`.
   - Reaktivitas granular Riverpod menggunakan `.select()` dan `Consumer` terlokalisir.
   - Penghindaran anonymous function pada method `build` melalui *method reference / tear-off*.
6. Menerapkan **Lazy Loading & Pagination (Infinite Scroll)** menggunakan `ListView.builder` dengan listener `ScrollController` dan indikator *loading* di akhir daftar.
7. Menerapkan **Optimasi Gambar**: penggunaan `cached_network_image`, pembatasan dimensi decoding memori (`memCacheWidth` & `memCacheHeight`), serta *placeholder* transisi shimmer.
8. Menerapkan **Strategi Caching Jaringan** (*Cache-First*, *Network-First*, *Stale-While-Revalidate*, *Cache-Only*) pada arsitektur Repository.
9. Mengonfigurasi **Dio Interceptor** untuk *Logging*, *Timeout*, otomatisasi *Retry* bertingkat (*exponential backoff* [1s, 2s, 5s]), serta kompresi *payload* dan validasi *ETag*.
10. Memvalidasi seluruh implementasi melalui pengujian otomatis (*Unit Testing* & *Widget Testing*) dengan status bersih (*green build*).

---

## 2. Dependensi & Arsitektur Proyek ([`pubspec.yaml`](pubspec.yaml))

Aplikasi dibangun di atas arsitektur Clean Architecture dan Riverpod dengan dependensi teroptimasi:

```yaml
dependencies:
  flutter:
    sdk: flutter

  # State Management & Reaktivitas Granular:
  riverpod: ^2.5.0
  flutter_riverpod: ^2.5.1

  # Komunikasi Jaringan, Interceptor & Caching:
  dio: ^5.11.1
  http: ^1.2.1

  # Optimasi Gambar & Disk Caching:
  cached_network_image: ^3.4.1

  # Navigasi & Penyimpanan Lokal:
  go_router: ^18.0.2
  sqflite: ^2.4.4+1
  path: ^1.9.1
  flutter_secure_storage: ^9.0.0
  intl: ^0.20.3
  cupertino_icons: ^1.0.8

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0
```

---

## 3. Praktikum Bagian 3: Flutter DevTools: Profiling CPU dan Memori

### A. Membuka Flutter DevTools
Untuk melakukan profiling performa yang valid dan akurat, aplikasi **wajib dijalankan dalam mode `--profile`**:

```bash
# Dari terminal direktori project
flutter run --profile

# Atau dengan menentukan device target secara eksplisit
flutter run -d <device_id> --profile
```

Setelah aplikasi berjalan di perangkat/emulator, buka DevTools di peramban:
- DevTools biasanya terbuka secara otomatis di browser, atau
- Buka alamat URL lokal: `http://127.0.0.1:9100` dan masukkan tautan debug/profiling service URI yang ditampilkan di terminal.

> [!IMPORTANT]
> **Catatan Krusial Mode Profiling:**  
> Selalu gunakan mode `--profile` (bukan `--debug` atau `--release`):
> - **Mode Debug:** Memiliki *overhead* instrumentasi yang sangat signifikan (runtime assertions, type checks, widget inspector hooks) sehingga metrik waktu eksekusi tidak mencerminkan performa nyata.
> - **Mode Release:** Seluruh ekstensi profiling dan debugging hooks dimatikan demi efisiensi biner produksi, sehingga DevTools tidak dapat dihubungkan.
> - **Mode Profile:** Mengompilasi kode mendekati kecepatan biner rilis native namun tetap mempertahankan service extension yang dibutuhkan untuk inspeksi DevTools.

---

### B. Tab Performance (CPU Profiling)
Tab Performance di DevTools menyediakan visualisasi komprehensif terkait bagaimana setiap frame grafis diproses:

1. **Flame Chart:**  
   Visualisasi *call stack* hierarkis per frame secara horizontal. Membantu mengidentifikasi fungsi mana yang memakan waktu eksekusi paling panjang (bottleneck) dan menemukan frame berwarna merah (*jank*).
2. **Timeline Events:**  
   Merekam event internal mesin Flutter seperti fase `build`, `layout`, `paint`, `GC` (Garbage Collection), serta request jaringan `HTTP`.
3. **Frame Chart:**  
   Grafik batang yang menampilkan durasi rendering tiap frame:
   - **Hijau (< 16 ms):** Frame berjalan mulus pada standar 60 FPS (atau < 8.3 ms untuk 120 FPS).
   - **Kuning (16 – 32 ms):** Frame mengalami sedikit keterlambatan, berisiko terasa tersendat (*micro-stutter*).
   - **Merah (> 32 ms):** Frame mengalami lonjakan waktu signifikan (*jank* berat), animasi terlihat patah-patah oleh mata pengguna.
4. **Track UI Thread vs Raster Thread:**  
   - **UI Thread:** Menjalankan logika bahasa pemrograman Dart, kalkulasi state, pemanggilan method `build()`, dan kalkulasi layout. Jika UI Thread memakan waktu > 16 ms, penyebabnya adalah widget build yang lambat atau komputasi berat sinkron di main thread.
   - **Raster Thread (GPU Thread):** Menjalankan instruksi Skia/Impeller untuk menggambar piksel (*rasterization*) dan mendekode citra gambar (*image decode*). Jika Raster Thread merah, penyebabnya adalah layer paint yang terlalu kompleks atau gambar beresolusi terlampau tinggi.

---

### C. Tab Memory (Memory Profiling)
Tab Memory digunakan untuk memonitor alokasi RAM dan mendeteksi kebocoran memori (*memory leak*):

1. **Heap Size:** Total kapasitas memori yang dialokasikan oleh Dart Virtual Machine dari sistem operasi.
2. **Used / External Memory:** 
   - *Used Memory:* Memori aktif yang ditempati objek Dart hidup.
   - *External Memory:* Memori native di luar Dart heap (seperti buffer gambar grafis dan tekstur).
3. **GC Events (Garbage Collection):**  
   Frekuensi pembersihan memori. GC yang terlalu sering terpicu menandakan adanya *memory churn* (pembuatan objek berumur pendek secara berlebihan di dalam loop atau frame build).
4. **Heap Snapshot:**  
   Mengambil potret instan seluruh instans objek di heap. Pengembang dapat memfilter berdasarkan nama class untuk mencari instans yang seharusnya sudah dibuang namun masih tertahan.
5. **Leak Detection:**  
   Membandingkan (*diff*) Heap Snapshot sebelum dan sesudah navigasi antar-halaman. Jika sebuah Page State, AnimationController, atau StreamSubscription masih tersisa setelah halaman di-*pop*, hal tersebut mengindikasikan adanya kebocoran memori.

---

### D. Praktik Profiling (6 Langkah SOP Praktikum)
Berikut adalah prosedur 6 langkah terstruktur dalam melakukan profiling aplikasi:
1. Jalankan aplikasi dalam mode profil: `flutter run --profile`.
2. Buka Flutter DevTools, lalu pilih tab **Performance**.
3. Klik tombol **Record**, kemudian gunakan aplikasi secara wajar (lakukan scrolling list, navigasi antar layar, dan manipulasi data).
4. Klik tombol **Stop**, lalu amati visualisasi bar frame untuk mendeteksi frame berwarna merah atau kuning.
5. Klik pada frame yang bermasalah, periksa **Flame Chart**, dan identifikasi fungsi teratas dengan durasi terlama.
6. Perbaiki kode sumber aplikasi (misalnya dengan optimasi algoritma, memindahkan komputasi ke background isolate via `compute`, atau mengisolasi widget rebuild), lalu ulangi profiling untuk memverifikasi perbaikan.

---

## 4. Praktikum Bagian 4: Mengurangi Widget Rebuild yang Tidak Perlu

### A. 5 Penyebab Utama Rebuild Berlebih
1. **`setState` pada root widget yang besar:** Memanggil `setState` di level Scaffold atas memicu pemanggilan ulang method `build()` pada seluruh anak pohon widget.
2. **Provider/Riverpod listener pada widget yang tidak memerlukannya:** Menempatkan `ref.watch(provider)` di widget kontainer utama saat data hanya dibutuhkan oleh satu widget teks kecil.
3. **`ListView.builder` tanpa `const` item:** Item statis di dalam list dibuat ulang terus-menerus setiap kali pengguna melakukan *scroll*.
4. **Anonymous function di `build` method:** Menulis closure `() => doSomething()` di dalam `build()` mengalokasikan objek Closure baru pada heap setiap frame rendering.
5. **`StatefulWidget` yang seharusnya `StatelessWidget`:** Menggunakan StatefulWidget padahal widget tidak memiliki internal state yang bermutasi.

---

### B. Lima Teknik Optimasi Rebuild (Sebelum vs Sesudah)

#### 1. Teknik A: Gunakan `const` Constructor
Widget bertipe `const` dikompilasi menjadi instans kanonikal tunggal di memori. Saat widget parent melakukan rebuild, Flutter mendeteksi kesamaan referensi dan **melewati (*skips*) fase build** pada widget bertipe `const`.

**Sebelum vs Sesudah:**
```dart
// Sebelum: rebuild tiap parent rebuild
Widget build(BuildContext context) {
  return Column(
    children: [
      Text('Judul'), // tidak const
      Icon(Icons.star), // tidak const
      MyCustomWidget(), // tidak const
    ],
  );
}

// Sesudah: hanya rebuild jika parameter berubah
Widget build(BuildContext context) {
  return const Column(
    children: [
      Text('Judul'),
      Icon(Icons.star),
      MyCustomWidget(),
    ],
  );
}
```

#### 2. Teknik B: Ekstrak Widget ke Class Terpisah
Memisahkan bagian UI dari method `build()` monolitik menjadi class `StatelessWidget` tersendiri memungkinkan Flutter mengisolasi siklus hidup dan dependensi rendering masing-masing item.

**Sebelum vs Sesudah:**
```dart
// Sebelum: semua di satu build method
class MyPage extends StatelessWidget {
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(100, (i) => Text('Item $i')), // rebuild semua
    );
  }
}

// Sesudah: item terpisah, bisa const
class MyPage extends StatelessWidget {
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(100, (i) => const MyItem()), // hanya MyItem rebuild
    );
  }
}

class MyItem extends StatelessWidget {
  const MyItem({super.key});
  @override
  Widget build(BuildContext context) => const Text('Item');
}
```

#### 3. Teknik C: Gunakan `RepaintBoundary` untuk Isolasi Paint
`RepaintBoundary` membuat layer rendering terpisah (*RenderObject layer*). Jika child widget di dalamnya mengalami animasi atau repaint, Flutter hanya menggambar ulang layer tersebut tanpa memicu repainting pada widget parent atau tetangganya.

```dart
// Hanya area ini yang di-repaint saat berubah
RepaintBoundary(
  child: ExpensiveWidget(),
)
```

#### 4. Teknik D: Riverpod `select` dan `Consumer` Terlokalisir
Secara default, `ref.watch(provider)` akan memicu rebuild widget setiap kali *apapun* nilai di dalam state provider berubah. Dengan menggunakan ekstensi `.select()`, widget hanya akan di-rebuild jika nilai spesifik yang dipilih mengalami perubahan.

```dart
// Hanya rebuild saat value.count berubah, bukan seluruh state
final count = ref.watch(counterProvider.select((s) => s.count));

// Gunakan Consumer dengan builder spesifik agar parent Scaffold tidak ikut ter-rebuild
Consumer(
  builder: (context, ref, child) {
    final value = ref.watch(provider);
    return Text('$value');
  },
)
```

#### 5. Teknik E: Hindari Anonymous Function di `build`
Menuliskan fungsi anonim inline (`() => ...`) menyebabkan closure baru dialokasikan ke memori setiap kali method `build()` dieksekusi. Menggunakan *tear-off* atau *method reference* menghindari alokasi closure berlebih dan menjaga referensi callback tetap stabil.

```dart
// Buruk: closure baru tiap build
onPressed: () => doSomething()

// Baik: method reference atau tear-off
onPressed: doSomething

// Atau gunakan callback yang sudah didefinisikan
onPressed: _handlePress
```

---

## 5. Praktikum Bagian 5: Lazy Loading, Pagination, dan Optimasi Gambar

### A. Lazy Loading dengan `ListView.builder`
`ListView.builder` hanya membangun widget item yang sedang terlihat di layar (*viewport*) ditambah sedikit *cache extent*. Prinsip utamanya:
1. **Gunakan `ListView.builder`:** Jangan gunakan `ListView(children: [...])` untuk data dinamis atau lebih dari 10 item.
2. **Item widget menggunakan `const` constructor:** Mencegah kalkulasi ulang item saat scroll.
3. **Hindari `Expanded` atau `Flexible` di dalam item:** Mengakibatkan *render flex crash* karena tinggi *ListView* secara default tidak terbatas (*unbounded height*).

---

### B. Pagination (Infinite Scroll)
Implementasi pemuatan halaman bertahap (*on-demand*) saat pengguna menggulir mendekati batas bawah daftar:

```dart
class PaginatedList extends ConsumerStatefulWidget {
  const PaginatedList({super.key});

  @override
  ConsumerState<PaginatedList> createState() => _PaginatedListState();
}

class _PaginatedListState extends ConsumerState<PaginatedList> {
  final _scrollController = ScrollController();
  final _items = <PerformanceItem>[];
  var _page = 1;
  var _isLoading = false;
  var _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadPage();
  }

  void _onScroll() {
    // Pemicu pagination: 200 piksel sebelum akhir daftar
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadPage();
    }
  }

  Future<void> _loadPage() async {
    if (_isLoading || !_hasMore) return;
    _isLoading = true;
    try {
      final newItems = await ref.read(itemRepositoryProvider).fetchPage(_page);
      if (newItems.isEmpty) {
        _hasMore = false;
      } else {
        _items.addAll(newItems);
        _page++;
      }
    } finally {
      _isLoading = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: _scrollController,
      itemCount: _items.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _items.length) {
          return const Center(child: CircularProgressIndicator());
        }
        return ItemTile(item: _items[index]);
      },
    );
  }
}
```

---

### C. 6 Teknik Optimasi Gambar

| Teknik | Deskripsi | Package / Solusi |
|:---|:---|:---|
| **Resize di server** | Meminta dimensi gambar yang sesuai (*thumbnail*), bukan resolusi penuh (*full-res*). | Backend / CDN |
| **Format modern** | Menggunakan WebP atau AVIF yang 30%–50% lebih kecil dibandingkan JPEG/PNG. | Server / CDN |
| **Cache lokal** | Menyimpan byte gambar ke disk lokal sehingga tidak perlu mengunduh ulang berkali-kali. | `cached_network_image` |
| **Placeholder** | Menampilkan animasi *shimmer* atau gambar *low-res* blur sebelum gambar asli selesai dimuat. | `fade_in_image`, `cached_network_image` |
| **Precache** | Memuat gambar ke memori sebelum dibutuhkan (misal saat masih di halaman sebelumnya). | `precacheImage` |
| **Memcache** | Membatasi dimensi decode gambar pada memori RAM sesuai ukuran kontainer tampilan. | `PaintingBinding.instance.imageCache`, `memCacheWidth: 300`, `memCacheHeight: 200` |

**Implementasi `CachedNetworkImage` di Proyek:**
```dart
CachedNetworkImage(
  imageUrl: item.imageUrl,
  placeholder: (context, url) => Container(
    color: Colors.grey.shade200,
    child: const Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  ),
  errorWidget: (context, url, error) => const Icon(Icons.error),
  memCacheWidth: 300, // Decode sesuai ukuran tampil, bukan ukuran asli gambar
  memCacheHeight: 200,
  fadeInDuration: const Duration(milliseconds: 200),
)
```

---

## 6. Praktikum Bagian 6: Optimasi Jaringan dan Caching

### A. Matriks 4 Strategi Caching

| Strategi | Cocok Untuk | Alur Implementasi |
|:---|:---|:---|
| **Cache-First** | Data jarang berubah (konfigurasi aplikasi, master data kategori). | Baca cache -> jika kosong, fetch API -> simpan cache baru. |
| **Network-First** | Data kritis real-time (chat pesan baru, saldo rekening, harga saham, stok). | Fetch API langsung -> simpan cache -> fallback ke cache jika request jaringan gagal. |
| **Stale-While-Revalidate** | Data semi-real-time (feed berita, daftar catatan, timeline media sosial). | Tampilkan data cache seketika ke UI -> fetch data segar di background -> perbarui UI & simpan cache. |
| **Cache-Only (Offline)** | Mode offline penuh (*plane mode*, tanpa koneksi internet). | Hanya membaca dari basis data lokal (SQLite / Hive / Drift). |

---

### B. Implementasi Repository dengan Cache (*Stale-While-Revalidate*)
Sesuai rancangan arsitektur pada Codelab Minggu 11:

```dart
class ItemRepository {
  final Dio _dio;
  final Box _localBox; // Hive / SQLite Storage

  ItemRepository(this._dio, this._localBox);

  Future<List<Item>> getItems({
    void Function(List<Item> cached)? onCachedData,
  }) async {
    // 1. Tampilkan cache segera (jika ada) ke UI
    final cached = _localBox.values.toList();
    if (cached.isNotEmpty) {
      onCachedData?.call(cached);
    }

    // 2. Fetch fresh data di background via Dio
    try {
      final response = await _dio.get('/items');
      final fresh = (response.data as List)
          .map((e) => Item.fromJson(e))
          .toList();

      // 3. Update local cache
      await _localBox.clear();
      await _localBox.addAll(fresh);

      // 4. Kembalikan fresh data untuk memperbarui UI
      return fresh;
    } catch (e) {
      // Jika error dan tidak ada cache sama sekali, lempar error
      if (cached.isEmpty) rethrow;
      return cached; // Return cache sebagai fallback offline
    }
  }
}
```

---

### C. Dio Interceptor untuk Logging, Timeout, dan Retry
Mengonfigurasi `Dio` dengan *custom interceptors* untuk ketahanan jaringan:

```dart
final dio = Dio(BaseOptions(
  baseUrl: 'https://api.example.com',
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 15),
  headers: {
    'Accept': 'application/json',
    'Accept-Encoding': 'gzip, deflate, br', // Kompresi payload
  },
));

// Retry Interceptor dengan jeda backoff bertingkat
dio.interceptors.add(RetryInterceptor(
  dio: dio,
  logPrint: print,
  retries: 3,
  retryDelays: const [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 5),
  ],
));

// Cache Interceptor dengan kebijakan Stale-While-Revalidate & ETag
dio.interceptors.add(CacheInterceptor(
  storage: CacheStorage(),
  policy: CachePolicy.staleWhileRevalidate,
));
```

---

### D. Kompresi & Payload Kecil
1. **Header Kompresi:** Mengirimkan `Accept-Encoding: gzip, deflate, br` agar server mengirimkan data dalam format terkompresi.
2. **Sparse Fieldsets / Partial Response:** Hanya meminta field yang dibutuhkan (misal query parameter `?fields=id,title,imageUrl` alih-alih seluruh objek besar).
3. **Batch Request:** Menggabungkan beberapa request kecil menjadi satu pemanggilan API untuk mengurangi *TCP handshake latency*.
4. **ETag & If-None-Match:** Memanfaatkan header ETag HTTP. Jika data di server belum berubah, server merespon dengan status `304 Not Modified` tanpa mengirimkan ulang payload body, sehingga menghemat kuota pengguna.

---

## 7. Implementasi Kode & Halaman Showcase Proyek

Halaman [`OptimizationShowcasePage`](lib/features/performance/presentation/pages/optimization_showcase_page.dart) telah diperluas menjadi **4 Tab Interaktif**:

1. **Tab 1: 1. Profiling DevTools**  
   Panduan lengkap perintah `--profile`, penjelasan Flame Chart & Memory Heap, tombol simulasi CPU blocking di UI Thread vs compute isolate, dan simulasi alokasi/pembersihan Heap memori.
2. **Tab 2: 2. Optimasi Rebuild**  
   Laboratorium 5 teknik optimasi rebuild, live counter badge, pengujian `const` child, switch isolasi `RepaintBoundary`, serta pembuktian Riverpod `.select()`.
3. **Tab 3: 3. Pagination & Gambar**  
   Tampilan live infinite scroll [`PaginatedListView`](lib/features/performance/presentation/widgets/paginated_list_widget.dart), kartu ringkasan 6 teknik optimasi gambar, dan rendering list dengan `CachedNetworkImage` berukuran `memCacheWidth: 300` & `memCacheHeight: 200`.
4. **Tab 4: 4. Jaringan & Cache**  
   Laboratorium [`NetworkCachingShowcaseWidget`](lib/features/performance/presentation/widgets/network_caching_showcase_widget.dart) dengan pemilih 4 strategi caching (ChoiceChips), toggle simulasi offline/error, badge sumber data dinamis, dan layar log aktivitas interceptor real-time.

---

## 8. Mini Project / Industry Challenge & Laporan Analisis

Sesuai instruksi penugasan praktikum Minggu 11 Bagian 8:
1. **Optimasi Berbasis Proyek (Minggu 7–10):** Menerapkan optimasi performa komprehensif pada proyek catatan offline eksisting dengan menggabungkan minimasi rebuild pohon widget, penambahan infinite scroll pagination, pemuatan gambar terkompresi dengan *caching*, dan arsitektur repositori *Stale-While-Revalidate*.
2. **Dokumen Analisis Lengkap ([`docs/performance-report.md`](docs/performance-report.md)):**  
   Dokumen analisis performa mendalam telah disusun mencakup:
   - **Baseline Metrics:** Pengukuran frame time (38.4–54.2 ms), jank count (24 frame merah/menit), dan memory heap (148.5 MB).
   - **Temuan Profiling:** Diagram alur waterfall Flame Chart sebelum vs sesudah, identifikasi kemacetan UI thread, dan memory churn.
   - **Optimasi Terpilih:** Rincian 5 teknik minimasi rebuild, arsitektur `ListView.builder` lazy loading, konfigurasi `memCacheWidth/Height`, serta strategi caching Dio.
   - **Hasil Verifikasi:** Penurunan drastis frame time menjadi 7.2–11.4 ms (bebas jank 60 FPS konsisten) dan pemangkasan alokasi RAM sebesar 60.8%.

---

## 9. Bukti Mesin Bersih (*Automated Verification*)

### A. Hasil `flutter analyze`
Analisis statis menunjukkan status bersih sempurna tanpa issue (**0 error, 0 warning**):

```text
Analyzing 11-Week-11-Optimasi-Performa...                       
No issues found! (ran in 1.8s)
```
*(Tercatat pada berkas [`screenshots/01_flutter_analyze_log.txt`](screenshots/01_flutter_analyze_log.txt))*

---

### B. Hasil `flutter test`
Seluruh **56 pengujian otomatis lolos 100% (*All tests passed!*)**:

```text
00:00 +0: loading test/add_note_test.dart
00:00 +1: AddNote berhasil menambahkan catatan ketika judul valid
...
00:02 +24: OptimizationShowcasePage Widget Tests Renders AppBar and both TabBar options
00:03 +28: Pagination and Caching Unit Tests fetchPage returns page items with proper limit and pagination
00:03 +29: Pagination and Caching Unit Tests Stale-While-Revalidate emits cached data first then returns fresh network data
00:03 +30: Pagination and Caching Unit Tests Cache-First returns local cache immediately if present without network
00:03 +31: Pagination and Caching Unit Tests Cache-Only returns local cache and empty if cache is empty
00:03 +32: Pagination and Caching Unit Tests RetryInterceptor tracks retry attempts on network error
00:03 +33: Pagination and Caching Unit Tests CacheStorage writes and reads cache entries correctly with ETag
00:03 +36: PaginatedList and NetworkCachingShowcase Widgets Tests PaginatedListView renders list items and header info card
00:03 +42: PaginatedList and NetworkCachingShowcase Widgets Tests NetworkCachingShowcaseWidget selects policies and executes requests
...
00:03 +56: All tests passed!
```
*(Tercatat pada berkas [`screenshots/02_flutter_test_log.txt`](screenshots/02_flutter_test_log.txt))*

---

## 10. Refleksi Mahasiswa (Jawaban 4 Pertanyaan Wajib)

Sesuai instruksi refleksi Codelab Minggu 11 Bagian 8, berikut adalah refleksi mendalam atas pelaksanaan praktikum:

### 1. Optimasi mana yang memberikan dampak terbesar dan mengapa?
> **Jawaban:**  
> Optimasi yang memberikan dampak terbesar secara langsung terhadap kehalusan visual (*smoothness*) adalah **pembatasan ukuran decoding memori gambar (`memCacheWidth` & `memCacheHeight`) yang dikombinasikan dengan `RepaintBoundary` pada item list**.  
> **Alasan:** Pada perangkat seluler, pemuatan gambar beresolusi tinggi tanpa batasan `memCache` akan memaksa GPU dan CPU mendekode jutaan piksel bitmap ke memori RAM Dart (*External Memory*), yang memicu lonjakan heap hingga lebih dari 140 MB dan memaksa *Garbage Collector* berjalan terus-menerus (*memory churn*). Selain itu, tanpa `RepaintBoundary`, setiap kali list digulir atau item dianimasikan, Flutter menggambar ulang seluruh canvas layar. Dengan mengunci `memCacheWidth: 300` dan mengisolasi paint boundary per item card, waktu eksekusi rendering per frame anjlok dari > 40 ms (jank berat) menjadi < 10 ms (hijau 60 FPS konsisten).

### 2. Bagaimana Anda memverifikasi bahwa optimasi benar-benar bekerja (bukan placebo)?
> **Jawaban:**  
> Verifikasi dilakukan secara empiris berbasis data mesin melalui tiga instrumen kuantitatif:
> 1. **Flutter DevTools Tab Performance & Flame Chart:** Membandingkan durasi frame sebelum vs sesudah pada mode `--profile`. Terbukti bahwa frame time turun dari kisaran 38–54 ms menjadi 7.2–11.4 ms, dan jumlah frame merah (*jank count*) turun menjadi 0.
> 2. **Flutter DevTools Tab Memory & Heap Snapshot:** Mengambil snapshot memori sebelum dan sesudah navigasi/scroll list. Terbukti konsumsi heap turun drastis dari 148.5 MB menjadi 58.2 MB dan frekuensi GC turun dari 18x/menit menjadi 2x/menit.
> 3. **Automated Testing & Rebuild Counters:** Membangun unit test dan widget test (seperti `optimizationMetricsProvider.select()` dan `rebuildTrackerProvider`) yang secara matematis menghitung frekuensi method `build()` dipanggil. Pengujian membuktikan bahwa widget bertipe `const` dan widget dengan `.select()` hanya me-rebuild 1 kali, sementara versi non-optimasi me-rebuild berulang-ulang setiap parent berubah.

### 3. Trade-off apa yang Anda hadapi (misalnya kompleksitas kode vs performa)?
> **Jawaban:**  
> Trade-off utama yang dihadapi meliputi:
> 1. **Kompleksitas Struktur Kode vs Performa Runtime:** Menerapkan teknik ekstraksi widget dan Riverpod `.select()` mengharuskan kode dipecah menjadi banyak class kecil terpisah (`NoteCardItem`, `SelectedCounterConsumerWidget`, `SelectedStatusConsumerWidget`) dan pembuatan model immutable yang granular. Hal ini menambah jumlah baris kode dan waktu penulisan awal (*boilerplate*), namun memberikan isolasi render dan efisiensi memori yang masif.
> 2. **Penggunaan Memori Tambahan untuk Layering (`RepaintBoundary`):** Menambahkan `RepaintBoundary` membutuhkan alokasi memori tambahan di GPU untuk menyimpan tekstur *offscreen buffer*. Jika diterapkan secara sembarangan pada widget yang terlalu kecil atau jarang berubah, hal ini justru membebani GPU. Oleh karena itu, `RepaintBoundary` harus ditempatkan secara selektif hanya pada widget yang sering me-repaint atau memiliki child yang kompleks (seperti item list bergambar dan animasi berulang).

### 4. Kapan sebaiknya optimasi premature dihindari?
> **Jawaban:**  
> Optimasi prematur (*premature optimization*) sebaiknya dihindari saat:
> 1. **Tahap Eksplorasi Prototipe & Validasi Fitur Baru:** Ketika arsitektur UI dan model bisnis masih sering berubah drastis, memikirkan micro-optimizations (seperti fine-tuning repaint boundaries atau custom isolates) akan memperlambat kecepatan iterasi pengembangan (*development velocity*).
> 2. **Tidak Ada Masalah Performa yang Terukur (*No Profiling Evidence*):** Sesuai prinsip rekayasa piranti lunak *"measure first, optimize second"*, jangan pernah berasumsi kode lambat tanpa bukti grafik DevTools. Selama frame rate stabil di 60 FPS dan konsumsi memori wajar, kode yang sederhana, bersih, dan mudah dibaca jauh lebih bernilai daripada kode yang terlalu rumit demi optimasi teoritis yang tidak berdampak nyata bagi pengguna.

---

## 11. Kesimpulan & Penutup

Praktikum Minggu 11 berhasil menuntaskan seluruh kompetensi industri dalam optimasi performa aplikasi mobile Flutter:
1. **Profiling & Diagnostic:** Menguasai operasional Flutter DevTools mode `--profile` untuk identifikasi *bottleneck* UI/Raster thread dan memori heap.
2. **Widget Rebuild Minimization:** Menghilangkan rebuild redundan melalui `const`, ekstraksi class, `RepaintBoundary`, dan reaktivitas selektif Riverpod `.select()`.
3. **Lazy Loading, Pagination & Gambar:** Menghadirkan infinite scrolling mulus dan optimasi caching gambar disk/RAM.
4. **Network Resilience & Caching:** Mengimplementasikan pola *Stale-While-Revalidate*, *Retry Interceptor* bertingkat, kompresi gzip/brotli, dan efisiensi payload ETag.
5. **Quality Assurance:** Seluruh berkas bersih dari issue analisis statis dan 100% lulus pada 56 skenario automated test.

