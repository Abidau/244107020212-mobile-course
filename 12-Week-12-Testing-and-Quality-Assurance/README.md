# Laporan Praktikum Minggu 12: Pengujian dan Jaminan Kualitas (Testing & Quality Assurance)

| Parameter | Data Mahasiswa |
|:---|:---|
| **Mata Kuliah** | Pemrograman Mobile |
| **NIM** | 244107020212 |
| **Nama** | Naufal Abid Aurizky |
| **Kelas** | TI - 3G |
| **Topik Praktikum** | Minggu 12: Testing and Quality Assurance (Unit Testing, Edge Cases, AAA Pattern, Asynchronous Code Testing, Fake Repository, Widget Testing, & Integration Testing) |
| **Repositori / Direktori** | `12-Week-12-Testing-and-Quality-Assurance` |

---

## 1. Pendahuluan & Tujuan Pembelajaran

Pengujian perangkat lunak (*Software Testing*) dan Jaminan Kualitas (*Quality Assurance / QA*) adalah disiplin penting dalam rekayasa aplikasi mobile modern. Aplikasi mobile beroperasi di lingkungan terdistribusi, interaktif, dan rawan variasi perangkat (*device fragmentation*). Tanpa pengujian otomatis yang andal, setiap perubahan kode (*refactoring* atau penambahan fitur baru) rentan menimbulkan cacat perangkat lunak (*bug*) dan kegagalan regresi (*regression*).

Flutter menyediakan infrastruktur pengujian otomatis kelas satu (*first-class testing support*) yang membagi level pengujian berdasarkan konsep **Piramida Pengujian (*The Test Pyramid*)**:

```
           / \
          /   \        Pengujian Integrasi (Integration Test)
         /-----\       Menguji alur end-to-end aplikasi utuh pada perangkat/emulator.
        /       \      Pengujian Widget (Widget Test)
       /---------\     Menguji render UI, hierarki widget, dan interaksi pengguna terisolasi.
      /           \    Pengujian Unit (Unit Test)
     /-------------\   Menguji fungsi murni, kelas logika, model, dan algoritma secara terisolasi.
```

### Tujuan Pembelajaran:
1. **Pengujian Unit & Kasus Tepi (Unit Testing & Edge Cases):**
   - Menulis pengujian berbasis perilaku (*behavior-driven*) untuk fungsi validasi logika murni.
   - Menerapkan pola standar industri **Arrange, Act, Assert (AAA)**.
   - Mengidentifikasi dan menguji **kasus tepi (*edge cases*)** seperti string kosong, spasi berlebih, karakter tab/newline, batas bawah/atas, karakter khusus, dan emoji.
2. **Pengujian Kode Asinkron & Dependensi (Async & Fake Repository):**
   - Memisahkan abstraksi kontrak sumber data menggunakan *interface* (`TaskRepository`).
   - Menerapkan prinsip *Dependency Inversion* pada service bisnis (`TaskService`).
   - Menggantikan ketergantungan API jaringan sungguhan dengan **Fake Repository** (`FakeTaskRepository`).
   - Menguji skenario asinkron (`async`/`await`), skenario sukses, dan penanganan kegagalan (*error handling*) agar exception tidak disembunyikan secara diam-diam.
3. **Pengujian Widget (Widget Testing):**
   - Merender pohon widget terisolasi menggunakan `WidgetTester` dan `pumpWidget`.
   - Menginspeksi elemen UI dan hierarki widget menggunakan matcher `find` (`find.text`, `find.byKey`, `find.byType`).
   - Mensimulasikan interaksi pengguna nyata melalui `enterText` dan `tap`.
   - Mengontrol pemompaan frame animasi dan rendering menggunakan `pumpAndSettle()`.
   - Menguji status-status penting UI: validasi formulir, pesan error, *empty state*, dan pembaruan daftar.
4. **Pengujian Integrasi & Regresi (Integration & Regression Testing):**
   - Mengonfigurasi paket `integration_test` bawaan Flutter SDK pada `pubspec.yaml`.
   - Menginisialisasi *test harness* perangkat dengan `IntegrationTestWidgetsFlutterBinding.ensureInitialized()`.
   - Menjalankan alur lengkap end-to-end pada perangkat native (`flutter test integration_test/app_test.dart -d <device_id>`).
   - Mencegah regresi melalui otomatisasi pengujian berkala (*continuous test suite*).

---

## 2. Dependensi Proyek & Arsitektur Direktori ([`pubspec.yaml`](pubspec.yaml))

Proyek dikonfigurasi sebagai package Flutter bernama `testing_lab` dengan dependensi pengujian bawaan SDK:

```yaml
name: testing_lab
description: "Proyek Praktikum Minggu 12 - Testing and Quality Assurance"
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ^3.13.3

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8

dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
  flutter_lints: ^6.0.0
```

### Struktur Direktori Pengujian:
```text
12-Week-12-Testing-and-Quality-Assurance/
├── integration_test/
│   └── app_test.dart               # Pengujian integrasi end-to-end aplikasi lengkap
├── lib/
│   ├── is_valid_task_title.dart     # Logika validasi judul tugas
│   ├── main.dart                    # Entry point aplikasi & UI daftar tugas (Scaffold, TextField, Button)
│   └── task_service.dart            # Kontrak TaskRepository & implementasi TaskService
├── test/
│   ├── is_valid_task_title_test.dart # Unit test validasi judul & kasus tepi (AAA pattern)
│   ├── task_service_test.dart       # Async unit test & dependency isolation (Fake Repository)
│   └── widget_test.dart             # Widget test UI rendering & interaksi pengguna
├── pubspec.yaml                     # Konfigurasi dependensi proyek
└── README.md                        # Laporan lengkap praktikum
```

---

## 3. Praktikum Bagian 3: Pengujian Unit dan Kasus Tepi

### A. Menulis Pengujian Berdasarkan Perilaku (*Behavior-Driven Unit Test*)
Fungsi yang diuji bertugas memeriksa aturan bisnis sederhana: judul tugas harus berisi teks setelah spasi di awal dan akhir diabaikan.

**Kode Logika Sumber (`lib/is_valid_task_title.dart`):**
```dart
bool isValidTaskTitle(String value) {
  return value.trim().isNotEmpty;
}
```

Pengujian ditulis pada `test/is_valid_task_title_test.dart` menggunakan fungsi `group()` dan `test()` dari paket `flutter_test`:

```dart
group('isValidTaskTitle - Pengujian Berdasarkan Perilaku', () {
  test('menerima judul yang berisi teks', () {
    expect(isValidTaskTitle('Belajar Flutter'), isTrue);
  });

  test('menolak teks kosong atau hanya spasi', () {
    expect(isValidTaskTitle(''), isFalse);
    expect(isValidTaskTitle('   '), isFalse);
  });
});
```

---

### B. Menerapkan Pola Arrange, Act, Assert (AAA)
Pola **Arrange, Act, Assert** adalah konvensi penulisan tes standar yang membagi pengujian menjadi 3 fase terstruktur:
1. **Arrange (Persiapan):** Menyiapkan data masukan, objek mock/fake, atau konfigurasi awal yang dibutuhkan.
2. **Act (Aksi):** Memanggil fungsi atau mengeksekusi operasi yang sedang diuji.
3. **Assert (Verifikasi):** Memvalidasi nilai hasil keluaran terhadap ekspektasi yang ditentukan menggunakan `expect()`.

```dart
group('isValidTaskTitle - Pola Arrange, Act, Assert (AAA)', () {
  test('menerima masukan valid dengan pola AAA eksplisit', () {
    // Arrange: siapkan data masukan yang diharapkan valid
    const input = 'Menyelesaikan Modul Pengujian';

    // Act: jalankan fungsi yang diuji
    final result = isValidTaskTitle(input);

    // Assert: periksa hasilnya sesuai ekspektasi bernilai true
    expect(result, isTrue);
  });

  test('menolak masukan kosong dengan pola AAA eksplisit', () {
    // Arrange: siapkan data masukan string kosong
    const emptyInput = '';

    // Act: jalankan fungsi yang diuji
    final result = isValidTaskTitle(emptyInput);

    // Assert: pastikan hasilnya bernilai false
    expect(result, isFalse);
  });
});
```

---

### C. Pengujian Kasus Tepi (*Edge Cases*)
Pengujian yang berkualitas tinggi tidak hanya menguji skenario ideal (*happy path*), namun juga mengantisipasi masukan tidak biasa, masukan kosong, whitespace tersembunyi, nilai batas (*boundary limits*), dan karakter multibyte:

```dart
group('isValidTaskTitle - Pengujian Kasus Tepi (Edge Cases)', () {
  test('menolak masukan dengan whitespace tab dan newline saja', () {
    // Memastikan karakter non-spasi seperti tab (\t) dan newline (\n) ditolak
    expect(isValidTaskTitle('\t\t'), isFalse);
    expect(isValidTaskTitle('\n\r\n'), isFalse);
    expect(isValidTaskTitle(' \t \n '), isFalse);
  });

  test('menerima teks yang diapit oleh spasi di awal dan akhir', () {
    // Spasi di awal dan akhir harus diabaikan oleh trim()
    const titleWithPadding = '   Membaca Dokumentasi Flutter   ';
    final result = isValidTaskTitle(titleWithPadding);
    expect(result, isTrue);
  });

  test('menerima batas bawah masukan satu karakter tunggal', () {
    // Batas minimum panjang teks
    const singleChar = 'A';
    expect(isValidTaskTitle(singleChar), isTrue);
  });

  test('menerima masukan teks panjang (nilai batas atas)', () {
    // Batas atas teks panjang (> 200 karakter)
    final longTitle = 'Refactoring dan otomatisasi unit test ' * 6;
    expect(isValidTaskTitle(longTitle), isTrue);
  });

  test('menerima masukan karakter simbol, angka, dan emoji', () {
    // Karakter khusus dan unicode emoji
    expect(isValidTaskTitle('12345'), isTrue);
    expect(isValidTaskTitle('#FlutterQA_2026!'), isTrue);
    expect(isValidTaskTitle('🚀 Deploy ke Production'), isTrue);
  });
});
```

---

## 4. Praktikum Bagian 4: Menguji Kode Asinkron dan Dependensi

### A. Memisahkan Kontrak Sumber Data (*Interface Segregation*)
Dalam unit testing, kode bisnis **tidak boleh bergantung langsung pada REST API atau database sungguhan** karena:
- Mengakibatkan pengujian lambat (*high latency*).
- Membutuhkan koneksi internet aktif dan autentikasi token/kredensial.
- Menimbulkan *flaky test* (pengujian gagal bukan karena kesalahan logika, melainkan gangguan server atau jaringan).

Oleh karena itu, dibuat kontrak antarmuka (*abstract interface*) dan kelas layanan (*service*):

**Kode Sumber Abstraksi (`lib/task_service.dart`):**
```dart
abstract interface class TaskRepository {
  Future<List<String>> getTasks();
}

class TaskService {
  TaskService(this._repository);

  final TaskRepository _repository;

  Future<List<String>> loadTasks() {
    return _repository.getTasks();
  }
}
```

---

### B. Mengganti API dengan Fake Repository
**Fake Repository** adalah implementasi tiruan yang menyederhanakan perilaku repositori tanpa dependensi eksternal, sehingga kondisi sukses maupun kegagalan jaringan dapat dikendalikan penuh di dalam pengujian.

**Implementasi Fake & Pengujian (`test/task_service_test.dart`):**
```dart
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({this.tasks = const [], this.error});

  final List<String> tasks;
  final Exception? error;

  @override
  Future<List<String>> getTasks() async {
    if (error != null) throw error!;
    return tasks;
  }
}
```

#### Skenario Pengujian:
1. **Meneruskan data dari repository secara asinkron:**
   ```dart
   test('meneruskan data dari repository', () async {
     // Arrange
     final fakeRepository = FakeTaskRepository(tasks: ['Baca materi']);
     final service = TaskService(fakeRepository);

     // Act
     final result = await service.loadTasks();

     // Assert
     expect(result, ['Baca materi']);
   });
   ```

2. **Memastikan error tidak berubah diam-diam menjadi daftar kosong (*Silent Failure Prevention*):**
   ```dart
   test('memastikan exception dilempar saat repository mengalami kegagalan (tidak diam-diam menjadi list kosong)', () async {
     // Arrange: Fake repository dengan error simulasi API/koneksi
     final expectedException = Exception('Koneksi jaringan terputus (503)');
     final fakeRepository = FakeTaskRepository(error: expectedException);
     final service = TaskService(fakeRepository);

     // Act & Assert: Memastikan exception diteruskan dan tidak ditelan (swallowed)
     expect(
       () async => await service.loadTasks(),
       throwsA(isA<Exception>()),
     );
   });
   ```

3. **Menguji daftar kosong dan integritas data banyak item:**
   ```dart
   test('mengembalikan daftar kosong ketika repository memang tidak memiliki data tugas', () async {
     final fakeRepository = FakeTaskRepository(tasks: const []);
     final service = TaskService(fakeRepository);
     final result = await service.loadTasks();
     expect(result, isEmpty);
   });
   ```

---

## 5. Praktikum Bagian 5: Pengujian Widget

### A. Membangun Widget dan Memeriksa Hasilnya
Pengujian widget merender UI secara virtual di memori menggunakan mesin tes Flutter tanpa perlu emulator grafis yang berat. Pengujian memeriksa keberadaan teks judul halaman:

```dart
testWidgets('menampilkan judul halaman tugas', (WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: Text('Daftar tugas'),
      ),
    ),
  );

  expect(find.text('Daftar tugas'), findsOneWidget);
});
```

---

### B. Menguji Interaksi Pengguna (*Simulating User Gestures & Form Input*)
Pengujian mensimulasikan alur pengguna yang mengetikkan judul tugas pada form, menekan tombol simpan, dan memverifikasi data baru muncul di daftar.

> [!TIP]
> **Penting Mengenai Waktu Rendering:**  
> Hindari penggunaan jeda waktu statis seperti `Future.delayed` hanya agar tes lulus! Gunakan `await tester.pumpAndSettle()` yang secara otomatis memompa frame animasi hingga pohon widget tenang (*settled*).

```dart
testWidgets('pengguna dapat memasukkan judul tugas dan menyimpannya', (WidgetTester tester) async {
  // Arrange: Render aplikasi utama
  await tester.pumpWidget(const MyApp());

  // Act: Masukkan teks pada TextField dengan Key 'task-title-field'
  await tester.enterText(
    find.byKey(const Key('task-title-field')),
    'Baca materi',
  );

  // Tekan tombol simpan dengan Key 'save-task-button'
  await tester.tap(find.byKey(const Key('save-task-button')));

  // Pompa seluruh microtask dan animasi hingga selesai
  await tester.pumpAndSettle();

  // Assert: Pastikan teks 'Baca materi' berhasil muncul pada daftar
  expect(find.text('Baca materi'), findsOneWidget);
  // Pastikan placeholder 'Belum ada tugas' sudah hilang
  expect(find.text('Belum ada tugas yang ditambahkan.'), findsNothing);
});
```

---

### C. Pengujian Kasus Tepi Antarmuka Pengguna
Pengujian memastikan validasi form bekerja dengan baik saat pengguna memasukkan teks kosong atau spasi:

```dart
testWidgets('menolak input kosong atau spasi dan menampilkan pesan error', (WidgetTester tester) async {
  // Arrange
  await tester.pumpWidget(const MyApp());

  // Act: Masukkan whitespace saja lalu klik simpan
  await tester.enterText(
    find.byKey(const Key('task-title-field')),
    '    ',
  );
  await tester.tap(find.byKey(const Key('save-task-button')));
  await tester.pumpAndSettle();

  // Assert: Harus memunculkan pesan validasi error
  expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
  expect(find.byType(Card), findsNothing);
});
```

---

## 6. Praktikum Bagian 6: Pengujian Integrasi dan Regresi

### A. Menjalankan Alur pada Perangkat / Target Nyata
Pengujian integrasi menguji keseluruhan subsistem aplikasi (UI, routing, state, dan event loop) secara bersamaan pada *host environment*.

**Kode Sumber Pengujian Integrasi (`integration_test/app_test.dart`):**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:testing_lab/main.dart' as app;

void main() {
  // Inisialisasi binding pengujian integrasi Flutter
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Pengujian Integrasi End-to-End & Uji Regresi', () {
    testWidgets('pengguna dapat menambahkan tugas', (tester) async {
      // 1. Eksekusi entry point utama aplikasi
      app.main();
      await tester.pumpAndSettle();

      // 2. Verifikasi kesiapan UI awal
      expect(find.text('Daftar tugas'), findsOneWidget);

      // 3. Masukkan teks tugas baru melalui keyboard virtual
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        'Baca materi',
      );

      // 4. Tekan tombol simpan
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();

      // 5. Verifikasi bahwa item tugas baru telah masuk ke dalam daftar UI
      expect(find.text('Baca materi'), findsOneWidget);
    });

    testWidgets('uji regresi: validasi pencegahan input kosong pada alur penuh aplikasi', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        '   ',
      );
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();

      expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
    });
  });
}
```

### B. Perintah Eksekusi Pengujian Integrasi:
```bash
# Menjalankan pengujian integrasi pada target perangkat (Windows Desktop / Emulator Android)
flutter test integration_test/app_test.dart -d windows
```

**Bukti Log Eksekusi Sukses:**
```text
00:00 +0: loading integration_test/app_test.dart
Building Windows application...                                    34.7s
√ Built build\windows\x64\runner\Debug\testing_lab.exe
00:00 +0: Pengujian Integrasi End-to-End & Uji Regresi pengguna dapat menambahkan tugas
00:01 +1: Pengujian Integrasi End-to-End & Uji Regresi uji regresi: validasi pencegahan input kosong pada alur penuh aplikasi
00:02 +2: (tearDownAll)
00:02 +2: All tests passed!
```

---

### C. Mencegah Regresi dengan Menguji Ulang (*Continuous Regression Testing*)
**Regresi** adalah kondisi di mana fitur yang sebelumnya berfungsi menjadi rusak setelah adanya modifikasi kode baru.
- **SOP Penanganan Bug:** Ketika bug ditemukan, tuliskan sebuah skenario pengujian baru yang mereproduksi kegagalan tersebut (*failing test*). Perbaiki kodenya hingga pengujian lulus (*green test*).
- **Otomatisasi Berkala:** Seluruh rangkaian pengujian (Unit Test, Widget Test, Integration Test) dijalankan secara berkala menggunakan perintah:
  ```bash
  flutter test
  ```

---

## 7. Praktikum Bagian 7: Menyusun Test Suite untuk Fitur Tugas

Berdasarkan panduan praktikum, pengujian disusun untuk menguji perilaku menyeluruh (*end-to-end behavior*) dari logika inti hingga antarmuka aplikasi dengan fokus kualitas dan kelengkapan skenario:

### A. Pencatatan 3 Skenario Perilaku
1. **Skenario 1 (Kasus Sukses / Happy Path):**
   - *Kondisi Awal:* Form input kosong, daftar tugas siap menerima masukan.
   - *Aksi:* Pengguna memasukkan judul tugas valid (`'Baca materi'`) dan menekan tombol simpan.
   - *Hasil yang Diharapkan:* Tugas baru berhasil disimpan dan muncul di dalam daftar antarmuka pengguna (`ListView`), field input dibersihkan kembali, dan tidak ada pesan error.
2. **Skenario 2 (Kasus Tepi / Boundary Edge Case):**
   - *Kondisi Awal:* Pengguna memasukkan judul tugas dengan banyak spasi di awal dan akhir (`'   Membaca Dokumentasi Flutter   '`) atau masukan satu karakter tunggal (`'A'`).
   - *Aksi:* Menekan tombol simpan atau menekan tombol `Enter` (*onSubmitted* keyboard).
   - *Hasil yang Diharapkan:* Sistem melakukan pemangkasan whitespace melalui `trim()`, memvalidasi teks bahwa isi tidak kosong, dan menyimpan tugas dengan format bersih.
3. **Skenario 3 (Kasus Kegagalan / Failure Case):**
   - *Kondisi Awal:* Pengguna memasukkan teks kosong (`''`) atau spasi/tab saja (`'   \t\n'`).
   - *Aksi:* Menekan tombol simpan tugas.
   - *Hasil yang Diharapkan:* Sistem menolak masukan, mencegah penambahan item kosong ke daftar tugas, dan menampilkan pesan kesalahan validasi interaktif: `"Judul tugas tidak boleh kosong"`.
   - *Kasus Kegagalan Repositori (Asinkron):* Jika sumber data mengalami gangguan koneksi, service melempar `Exception` secara eksplisit dan tidak menyembunyikan error menjadi daftar kosong secara diam-diam (*silent failure*).

---

### B. Hasil Pemeriksaan Kode Terpadu (Clean Code & Linting)

Sebelum melangkah ke tahap pelaporan, seluruh pemeriksaan kualitas dijalankan melalui CLI:

1. **Analisis Statis Kode (`flutter analyze`):**
   ```bash
   flutter analyze
   ```
   *Output Terminal:*
   ```text
   Analyzing 12-Week-12-Testing-and-Quality-Assurance...           
   No issues found! (ran in 7.9s)
   ```
   > Status: Bersih tanpa error, tanpa warning, dan mematuhi aturan standar `flutter_lints`.

2. **Uji Seluruh Unit & Widget Suite (`flutter test`):**
   ```bash
   flutter test
   ```
   *Output Terminal:*
   ```text
   00:02 +21: All tests passed!
   ```

3. **Uji Integrasi End-to-End pada Target Perangkat (`flutter test integration_test/app_test.dart -d windows`):**
   ```bash
   flutter test integration_test/app_test.dart -d windows
   ```
   *Output Terminal:*
   ```text
   Building Windows application... 34.7s
   √ Built build\windows\x64\runner\Debug\testing_lab.exe
   00:02 +2: All tests passed!
   ```

---

## 8. Praktikum Bagian 8: Cakupan Pengujian, Tugas, dan Refleksi

### A. Laporan Cakupan Pengujian (*Code Coverage Report*)
Untuk menghasilkan laporan cakupan pengujian unit dan widget secara objektif, pengujian dieksekusi dengan flag `--coverage`:

```bash
flutter test --coverage
```

Perintah di atas menghasilkan berkas metrik `coverage/lcov.info`. Dari analisis berkas LCOV tersebut, diperoleh persentase cakupan baris eksekusi (*Line Coverage*) sebagai berikut:

| Berkas Sumber Kode (`lib/`) | Total Baris Kode (LF) | Baris Tereksekusi Pengujian (LH) | Persentase Cakupan (*Coverage*) | Keterangan Evaluasi |
|:---|:---:|:---:|:---:|:---|
| [`lib/is_valid_task_title.dart`](lib/is_valid_task_title.dart) | 2 | 2 | **100.0%** | Seluruh cabang logika validasi diuji penuh. |
| [`lib/task_service.dart`](lib/task_service.dart) | 10 | 10 | **100.0%** | Kontrak, service, dan repositori in-memory teruji penuh. |
| [`lib/main.dart`](lib/main.dart) | 47 | 45 | **95.74%** | Seluruh state UI teruji (2 baris fungsi `main()` dieksekusi pada test integrasi). |
| **Total Akumulatif** | **59** | **57** | **96.61%** | **Sangat Baik (Kategori Enterprise QA)** |

> [!NOTE]
> **Makna Angka Cakupan (Coverage as a Guide):**  
> Angka cakupan 96.6% membuktikan bahwa hampir seluruh baris instruksi dijalankan selama pengujian. Namun, sebagaimana ditekankan pada modul praktikum, angka cakupan hanyalah petunjuk dan bukan jaminan mutlak bahwa semua perilaku telah bebas cacat. Oleh karena itu, pengujian tetap dilengkapi dengan audit skenario kasus tepi (*edge cases*) dan pengujian kegagalan (*failure testing*).

---

### B. Jawaban Refleksi Praktikum

Berikut adalah analisis dan refleksi mendalam atas implementasi pengujian yang telah dikerjakan:

#### 1. Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?
* **Bug Masukan Whitespace Tersembunyi (*Whitespace-Only Input*):**  
  Jika hanya mengandalkan pengecekan standar `value.isNotEmpty`, masukan berupa spasi kosong (`"   "`), tabulasi (`"\t"`), atau newline (`"\n"`) akan dianggap valid. Hal ini menyebabkan tersimpannya data kosong tak kasat mata (*ghost tasks*) ke dalam basis data dan merusak tampilan antarmuka. Melalui unit test kasus tepi `isValidTaskTitle`, kelemahan ini berhasil dicegah dengan memvalidasi pemangkasan `value.trim().isNotEmpty`.
* **Kegagalan Tersembunyi pada Operasi Asinkron (*Silent Failure*):**  
  Pada kode pemanggilan API atau database, sering kali terjadi kecenderungan penulisan `catch (e) { return []; }`. Tanpa pengujian `throwsA(isA<Exception>())` pada `TaskService`, kesalahan jaringan akan hilang secara diam-diam dan pengguna akan keliru menganggap daftar tugas memang kosong, bukannya menerima pemberitahuan bahwa server sedang mengalami kendala.
* **Bug Sinkronisasi Antarmuka Pengguna (*UI State & Controller Out-of-Sync*):**  
  Tanpa pengujian widget, mudah terjadi *human error* seperti lupa memanggil `_taskController.clear()` setelah tombol simpan ditekan, atau lupa memanggil `setState()` sehingga item baru tidak langsung dirender ke pohon widget.

---

#### 2. Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?
* **Bagian yang Memerlukan Fake:**  
  Lapisan akses data atau repositori (`TaskRepository`). Di lingkungan produksi, repositori ini berkomunikasi dengan jaringan internet (REST API / GraphQL) atau penyimpanan lokal fisik (SQLite / SharedPreferences).
* **Bagaimana Fake Menghadirkan Konsistensi Pengujian:**  
  * **Deterministik & Cepat:** Fake beroperasi murni di memori RAM tanpa *latency* jaringan, tanpa jeda transmisi soket, dan tanpa proses pembacaan disk yang lambat.
  * **Bebas dari Dependensi Eksternal (*No External Flakiness*):** Pengujian tidak akan gagal secara acak (*flaky*) akibat koneksi WiFi terputus, kuota habis, server staging *down*, atau token otorisasi kedaluwarsa.
  * **Kendali Skenario Penuh:** Pengembang dapat secara presisi merekayasa skenario sukses instan maupun skenario kegagalan ekstrem (seperti simulasi HTTP 500, timeout, payload korup) hanya dengan mengoper objek `FakeTaskRepository(error: Exception(...))` tanpa perlu mematikan koneksi internet server sungguhan.

---

#### 3. Apa perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?
* **Nilai Pengujian Widget (*Widget Test*):**  
  * **Fokus:** Berfokus pada komponen UI dan reaksi widget secara terisolasi di dalam *virtual headless test environment*.
  * **Keunggulan:** Berjalan sangat cepat (dalam hitungan milidetik), memungkinkan verifikasi detail tata letak (*layout*), validasi kemunculan pesan error saat input kosong, serta memastikan pemompaan animasi (*frame pumping*) berjalan mulus dengan `pumpAndSettle()`.
  * **Batasan:** Tidak menjalankan kode native platform (seperti jendela native Windows atau Activity Android) dan tidak memverifikasi integrasi antar proses sistem operasi.
* **Nilai Pengujian Integrasi (*Integration Test*):**  
  * **Fokus:** Berfokus pada keutuhan aplikasi (*end-to-end integration*) saat biner aplikasi utuh (`testing_lab.exe`) dikompilasi dan dijalankan langsung di lingkungan sistem operasi sesungguhnya.
  * **Keunggulan:** Memberikan tingkat kepastian (*confidence level*) paling tinggi bahwa antarmuka pengguna, perutean aplikasi, *event loop* Dart, integrasi grafis sistem operasi, dan fungsi `main()` bekerja bersama secara harmonis tanpa *runtime crash*.

---

### C. Referensi Pendukung
1. Modul Kuliah & Slide Minggu 12: *Testing dan Jaminan Kualitas*, Pemrograman Mobile.
2. Dokumentasi Resmi Flutter: [Testing Flutter Apps](https://docs.flutter.dev/testing).
3. Dokumentasi Resmi Flutter: [An Introduction to Widget Testing](https://docs.flutter.dev/cookbook/testing/widget/introduction).
4. Dokumentasi Resmi Flutter: [Integration Testing](https://docs.flutter.dev/testing/integration-tests).
5. Dokumentasi Paket Dart: [Package `test`](https://pub.dev/packages/test) & [Package `flutter_test`](https://api.flutter.dev/flutter/flutter_test/flutter_test-library.html).

---

## 9. Matriks Perbandingan Jenis Pengujian & Rekapitulasi Hasil (100% Green Build)

### A. Matriks Perbandingan Jenis Pengujian

| Parameter Evaluasi | Unit Testing | Widget Testing | Integration Testing |
|:---|:---|:---|:---|
| **Objek Pengujian** | Fungsi murni, method, model data, class service | Widget individual, layout tree, interaksi gestur | Aplikasi utuh (*end-to-end flow*) |
| **Kecepatan Eksekusi** | Sangat Cepat (milidetik) | Cepat (1 – 2 detik) | Lebih Lambat (30 – 60 detik karena build native) |
| **Ketergantungan UI** | Tidak ada (*Headless*) | Pohon widget virtual di memori | Menjalankan binary aplikasi pada perangkat nyata |
| **Ketergantungan Eksternal** | Isolasi penuh (menggunakan Fake/Mock) | Terisolasi (Fake/Mock) | Nyata / Terintegrasi |
| **Tingkat Kepercayaan (*Confidence*)**| Rendah ke Sedang (hanya logika unit) | Sedang ke Tinggi (fungsionalitas UI) | Sangat Tinggi (pengalaman nyata pengguna) |
| **Perintah Eksekusi** | `flutter test test/<file>_test.dart` | `flutter test test/widget_test.dart` | `flutter test integration_test/ -d <device>` |

---

### B. Rekapitulasi Seluruh Kasus Uji Otomatis

| No | File Pengujian | Nama Kasus Uji | Kategori | Status |
|:---:|:---|:---|:---|:---:|
| 1 | `is_valid_task_title_test.dart` | menerima judul yang berisi teks | Unit Test | **PASSED** |
| 2 | `is_valid_task_title_test.dart` | menolak teks kosong atau hanya spasi | Unit Test | **PASSED** |
| 3 | `is_valid_task_title_test.dart` | menerima masukan valid dengan pola AAA eksplisit | Unit Test (AAA) | **PASSED** |
| 4 | `is_valid_task_title_test.dart` | menolak masukan kosong dengan pola AAA eksplisit | Unit Test (AAA) | **PASSED** |
| 5 | `is_valid_task_title_test.dart` | menolak masukan dengan whitespace tab dan newline saja | Kasus Tepi (Edge Case) | **PASSED** |
| 6 | `is_valid_task_title_test.dart` | menerima teks yang diapit oleh spasi di awal dan akhir | Kasus Tepi (Edge Case) | **PASSED** |
| 7 | `is_valid_task_title_test.dart` | menerima batas bawah masukan satu karakter tunggal | Kasus Tepi (Boundary) | **PASSED** |
| 8 | `is_valid_task_title_test.dart` | menerima masukan teks panjang (nilai batas atas) | Kasus Tepi (Boundary) | **PASSED** |
| 9 | `is_valid_task_title_test.dart` | menerima masukan karakter simbol, angka, dan emoji | Kasus Tepi (Unicode) | **PASSED** |
| 10 | `task_service_test.dart` | meneruskan data dari repository | Async Unit Test | **PASSED** |
| 11 | `task_service_test.dart` | memastikan exception dilempar saat repository gagal | Error Handling Test | **PASSED** |
| 12 | `task_service_test.dart` | mengembalikan daftar kosong jika repository tidak memiliki data | Async Edge Case | **PASSED** |
| 13 | `task_service_test.dart` | meneruskan banyak item tugas dengan urutan konsisten | Multi-data Integrity | **PASSED** |
| 14 | `task_service_test.dart` | mengembalikan tugas awal bawaan secara asinkron | Repository Concrete Test | **PASSED** |
| 15 | `task_service_test.dart` | dapat menambahkan tugas baru ke penyimpanan memori | Repository Mutation Test | **PASSED** |
| 16 | `widget_test.dart` | menampilkan judul halaman tugas | Widget Test | **PASSED** |
| 17 | `widget_test.dart` | menampilkan judul halaman tugas pada aplikasi lengkap | Widget Test | **PASSED** |
| 18 | `widget_test.dart` | pengguna dapat memasukkan judul tugas dan menyimpannya | Widget User Interaction | **PASSED** |
| 19 | `widget_test.dart` | menolak input kosong atau spasi dan menampilkan pesan error | Widget Form Validation | **PASSED** |
| 20 | `widget_test.dart` | dapat menambahkan beberapa tugas secara berurutan | Widget Multi-entry | **PASSED** |
| 21 | `widget_test.dart` | pengguna dapat menyimpan tugas melalui aksi submit keyboard | Widget Keyboard Event | **PASSED** |
| 22 | `integration_test/app_test.dart` | pengguna dapat menambahkan tugas pada binary aplikasi utuh | Integration Test (E2E) | **PASSED** |
| 23 | `integration_test/app_test.dart` | uji regresi: validasi pencegahan input kosong alur penuh | Integration Regression | **PASSED** |

> **Total Pengujian Otomatis:** 23 Kasus Uji  
> **Hasil Analisis Statis (`flutter analyze`):** **No issues found (0 warnings, 0 errors)**  
> **Cakupan Baris (*Code Coverage*):** **96.61%**  
> **Status Akhir Proyek:** **100% Passed (All tests passed, 0 failures, 0 errors)**

---

## 10. Kesimpulan

1. **Penerapan Unit Testing & Kasus Tepi:** Menghadirkan umpan balik yang cepat dan akurat dalam memastikan logika validasi murni (`isValidTaskTitle`) menangani seluruh spektrum masukan secara tangguh, mulai dari kasus ideal hingga masukan ekstrem (whitespace, nilai batas, unicode).
2. **Pola Fake Repository:** Menjamin bahwa pengujian asinkron (`TaskService`) berjalan konsisten, deterministik, dan terisolasi tanpa risiko ketergantungan jaringan eksternal, sekaligus memastikan penanganan kegagalan (*exception*) tidak disembunyikan.
3. **Pengujian Widget:** Membuktikan bahwa interaksi pengguna (input teks, penekanan tombol simpan, penekanan tombol keyboard enter) memicu pembaruan antarmuka secara presisi serta menampilkan umpan balik validasi secara tepat.
4. **Pengujian Integrasi End-to-End:** Memberikan jaminan kualitas tertinggi dengan memvalidasi biner native aplikasi (`testing_lab.exe`) bahwa seluruh alur kerja berjalan mulus dari peluncuran awal hingga manipulasi data pada platform target.
5. **Cakupan Pengujian Tinggi (96.61%):** Memastikan basis kode aplikasi terlindungi secara komprehensif dari potensi cacat perangkat lunak dan regresi fungsional di masa mendatang.
