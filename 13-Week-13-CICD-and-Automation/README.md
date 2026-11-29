# Laporan Praktikum Minggu 13: CI/CD dan Otomatisasi (Continuous Integration & Automation)

| Parameter | Data Mahasiswa |
|:---|:---|
| **Mata Kuliah** | Pemrograman Mobile |
| **NIM** | 244107020212 |
| **Nama** | Naufal Abid Aurizky |
| **Kelas** | TI - 3G |
| **Topik Praktikum** | Minggu 13: CI/CD dan Otomatisasi (Workflow GitHub Actions, Static Analysis, Automated Testing, Build Artifacts APK & AAB, Semantic Versioning, Secrets & Pipeline Security) |
| **Repositori / Direktori** | `13-Week-13-CICD-and-Automation` |

---

## 1. Pendahuluan & Konsep Utama

Pengembangan aplikasi mobile modern menuntut kecepatan iterasi, keandalan kode, dan konsistensi kualitas. Tanpa otomatisasi, proses verifikasi kode (*code formatting*, *linting*, *unit & widget testing*) dan pembuatan paket biner (*building APK/AAB*) harus dilakukan secara manual di mesin lokal pengembang. Hal ini rentan terhadap kesalahan manusia (*human error*), inkonsistensi lingkungan (*"works on my machine syndrome"*), dan keterlambatan rilis.

Untuk mengatasi tantangan tersebut, diterapkan konsep **CI/CD (*Continuous Integration & Continuous Delivery/Deployment*)**:

```
+----------------------------------------------------------------------------------------------------+
|                                    ALUR PIPELINE CI/CD FLUTTER                                     |
+----------------------------------------------------------------------------------------------------+
|                                                                                                    |
|  [ Developer ]                                                                                     |
|        │                                                                                           |
|        ▼ (git push / pull request)                                                                 |
|  [ GitHub Repository ]                                                                             |
|        │                                                                                           |
|        ▼ (Trigger Event)                                                                           |
|  [ GitHub Actions Runner (ubuntu-latest) ]                                                         |
|        │                                                                                           |
|        ├─► 1. Checkout Repository (`actions/checkout@v4`)                                          |
|        ├─► 2. Setup Flutter SDK (`subosito/flutter-action@v2`)                                     |
|        ├─► 3. Install Dependencies (`flutter pub get`)                                             |
|        ├─► 4. Code Format Check (`dart format --output=none --set-exit-if-changed .`)              |
|        ├─► 5. Static Code Analysis (`flutter analyze --fatal-infos`)                               |
|        ├─► 6. Automated Test Suite (`flutter test --coverage`)                                     |
|        │                                                                                           |
|        ▼ (Jika Semua Tahap Verifikasi Lolos - Fail Fast Gate)                                      |
|        ├─► 7. Build Release APK (`flutter build apk --release`)                                    |
|        ├─► 8. Build Release AAB (`flutter build appbundle --release`)                              |
|        │                                                                                           |
|        ▼ (Penyimpanan Hasil Build)                                                                  |
|        └─► 9. Upload Artifacts (`actions/upload-artifact@v4` -> `android-builds`)                   |
|                                                                                                    |
+----------------------------------------------------------------------------------------------------+
```

### Prinsip Utama CI/CD:
1. **Continuous Integration (CI):** Mengintegrasikan perubahan kode dari berbagai kontributor ke repositori utama secara berkala. Setiap integrasi diverifikasi otomatis oleh mesin (*linter*, *formatter*, *test runner*) untuk mendeteksi cacat sedini mungkin (*Fail-Fast Principle*).
2. **Continuous Delivery (CD):** Memastikan kode yang lolos pengujian selalu berada dalam kondisi siap rilis (*deployable state*), menghasilkan artefak biner (*APK/AAB*) secara otomatis.
3. **Reproducibility & Traceability:** Build dijalankan pada runner bersih (*clean containerized environment*), menghubungkan commit hash tertentu dengan biner artefak yang dihasilkan.

---

## 2. Struktur Proyek & Dependensi

Proyek dikonfigurasi sebagai aplikasi Flutter dengan spesifikasi file [`pubspec.yaml`](pubspec.yaml) dan aturan linter pada [`analysis_options.yaml`](analysis_options.yaml):

### Dependensi Proyek ([`pubspec.yaml`](pubspec.yaml))
```yaml
name: testing_lab
description: "Proyek Praktikum Minggu 13 - CI/CD and Automation"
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

### Pohon Direktori Proyek
```text
13-Week-13-CICD-and-Automation/
├── .github/
│   └── workflows/
│       └── flutter-ci.yml          # Konfigurasi deklaratif GitHub Actions Workflow
├── android/                        # Konfigurasi native Android (Gradle, Manifest, Styles)
├── ios/                            # Konfigurasi native iOS (Xcode project, Info.plist)
├── lib/
│   ├── is_valid_task_title.dart     # Logika validasi judul tugas
│   ├── main.dart                    # Entry point aplikasi UI (Daftar Tugas)
│   └── task_service.dart            # Abstraksi TaskRepository & implementasi TaskService
├── test/
│   ├── is_valid_task_title_test.dart # Pengujian unit & kasus tepi validasi judul
│   ├── task_service_test.dart       # Pengujian asinkron & Fake Repository
│   └── widget_test.dart             # Pengujian widget rendering & interaksi UI
├── analysis_options.yaml            # Konfigurasi static analyzer (flutter_lints)
├── pubspec.yaml                     # Manifest dependensi & versioning aplikasi
└── README.md                        # Laporan praktikum lengkap
```

---

## 3. Praktikum Bagian 3: Membuat Workflow CI Flutter

### 3.1. Pembuatan File Workflow ([`.github/workflows/flutter-ci.yml`](.github/workflows/flutter-ci.yml))

Workflow Continuous Integration didefinisikan menggunakan format YAML pada direktori `.github/workflows/flutter-ci.yml`:

```yaml
name: Flutter CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  test-and-build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      - run: flutter pub get
      - run: dart format --output=none --set-exit-if-changed .
      - run: flutter analyze --fatal-infos
      - run: flutter test --coverage
```

### 3.2. Penjelasan Konfigurasi Tiap Bagian

| Komponen / Perintah | Fungsi & Penjelasan Teknis |
|:---|:---|
| `name: Flutter CI` | Memberikan nama pengenal workflow yang tampil pada antarmuka tab **Actions** di GitHub. |
| `on: [push, pull_request]` | Menentukan *trigger event*. Workflow akan aktif secara otomatis setiap kali ada `git push` ke branch `main`, atau saat *Pull Request* diajukan menuju branch `main`. |
| `workflow_dispatch:` | Memungkinkan pemicuan workflow secara manual (*manual trigger*) dari web UI GitHub tanpa memerlukan commit baru. Sangat berguna untuk pengujian pipeline. |
| `permissions: contents: read` | Menerapkan prinsip keamanan **Least Privilege**. Runner hanya diberikan izin membaca repositori, mencegah modifikasi repositori yang tidak disengaja. |
| `concurrency: cancel-in-progress: true` | Mengoptimalkan konsumsi runner. Jika ada commit baru di-push pada branch yang sama saat workflow sebelumnya masih berjalan, pipeline lama akan langsung dibatalkan dan digantikan oleh build terbaru. |
| `runs-on: ubuntu-latest` | Menetapkan sistem operasi runner menggunakan mesin virtual Linux Ubuntu terbaru yang disediakan oleh infrastruktur GitHub Actions. |
| `actions/checkout@v4` | Mengunduh source code repositori ke workspace runner GitHub Actions agar dapat diproses oleh langkah-langkah berikutnya. |
| `subosito/flutter-action@v2` | Menyiapkan environment Flutter SDK versi `stable` pada runner beserta path executable `flutter` dan `dart`. |
| `flutter pub get` | Mengunduh dan memulihkan seluruh dependensi eksternal yang dideklarasikan pada `pubspec.yaml`. |
| `dart format --output=none --set-exit-if-changed .` | Memeriksa format kode Dart sesuai gaya resmi (*style guide*). Opsi `--output=none` menyembunyikan cetakan file yang tidak berubah, dan `--set-exit-if-changed` mengembalikan exit code `1` (gagal) jika ada kode yang belum diformat. |
| `flutter analyze --fatal-infos` | Menjalankan static code analyzer. Flag `--fatal-infos` memastikan bahwa peringatan setingkat *information* atau *warning* dianggap sebagai error fatal yang menggagalkan pipeline. |
| `flutter test --coverage` | Menjalankan seluruh pengujian unit dan pengujian widget yang ada di folder `test/`, sekaligus menghasilkan laporan cakupan kode (*code coverage report*) pada direktori `coverage/lcov.info`. |

### 3.3. Verifikasi Secara Lokal (Local Pre-Commit Verification)

Sesuai instruksi modul praktikum, sebelum kode di-push ke remote repository, pengembang **wajib** menjalankan seluruh perintah verifikasi secara lokal:

1. **Pemeriksaan Format Kode (`dart format`):**
   ```powershell
   dart format --output=none --set-exit-if-changed .
   ```
   *Hasil Eksekusi:*
   ```text
   Formatted 6 files (0 changed) in 0.07 seconds.
   ```
   *Catatan:* Jika ada file yang belum terformat, jalankan perintah `dart format .` untuk merapikan seluruh file secara otomatis sebelum commit.

2. **Analisis Kode Statis (`flutter analyze`):**
   ```powershell
   flutter analyze --fatal-infos
   ```
   *Hasil Eksekusi:*
   ```text
   Analyzing 13-Week-13-CICD-and-Automation...
   No issues found! (ran in 3.1s)
   ```

3. **Pengujian Otomatis & Coverage (`flutter test`):**
   ```powershell
   flutter test --coverage
   ```
   *Hasil Eksekusi:*
   ```text
   00:00 +0: loading test/is_valid_task_title_test.dart
   00:00 +9: test/task_service_test.dart: TaskService meneruskan data dari repository
   00:00 +10: test/task_service_test.dart: memastikan exception dilempar saat repository gagal
   00:01 +15: test/widget_test.dart: menampilkan judul halaman tugas
   00:01 +17: test/widget_test.dart: pengguna dapat memasukkan judul tugas dan menyimpannya
   00:01 +18: test/widget_test.dart: menolak input kosong atau spasi dan menampilkan pesan error
   00:02 +21: All tests passed!
   ```

> [!IMPORTANT]
> **Prinsip Kejujuran Pipeline:** Jangan pernah menghapus atau menonaktifkan step pemeriksaan pengujian hanya agar workflow terlihat berwarna hijau di GitHub. Jika ada test yang gagal, akar masalah (*bug*) pada kode harus diselesaikan hingga seluruh suite pengujian lulus secara alami.

---

## 4. Praktikum Bagian 4: Membangun dan Menyimpan APK/AAB

### 4.1. Menambahkan Langkah Build ke Workflow

Setelah tahap verifikasi pengujian lulus, workflow diperluas untuk mengompilasi aplikasi ke dalam format biner rilis dan mengunggahnya sebagai artefak GitHub Actions:

```yaml
      - run: flutter build apk --release
      - run: flutter build appbundle --release
      - uses: actions/upload-artifact@v4
        with:
          name: android-builds
          path: |
            build/app/outputs/flutter-apk/app-release.apk
            build/app/outputs/bundle/release/app-release.aab
          if-no-files-found: error
          retention-days: 7
```

### 4.2. Perbandingan Format APK vs AAB

| Parameter | APK (*Android Package Kit*) | AAB (*Android App Bundle*) |
|:---|:---|:---|
| **Ekstensi File** | `.apk` | `.aab` |
| **Tujuan Penggunaan** | Pengujian manual (*sideloading*), distribusi internal (QA Team, Firebase App Distribution). | Distribusi resmi melalui toko aplikasi **Google Play Store**. |
| **Struktur Biner** | Monolitik; berisi seluruh arsitektur CPU (`arm64-v8a`, `armeabi-v7a`, `x86_64`) dan seluruh densitas aset bahasa/layar dalam satu file utuh. | Paket modular; diproses oleh Google Play *Dynamic Delivery* untuk meng-generate split APK sesuai spesifikasi perangkat pengguna. |
| **Ukuran Instalasi** | Relatif lebih besar karena mencakup semua resource universal. | Jauh lebih hemat (hingga 35-50% lebih kecil bagi pengguna akhir). |
| **Instalasi Langsung** | Dapat di-install langsung ke perangkat Android via ADB atau file manager (`adb install app-release.apk`). | Tidak dapat di-install langsung tanpa bantuan *bundletool* untuk mengekstrak APK set. |

### 4.3. Konfigurasi Upload Artefak (`actions/upload-artifact@v4`)

- **`name: android-builds`**: Nama file arsip ZIP artefak yang akan tampil di halaman ringkasan run workflow.
- **`path`**: Menentukan jalur biner hasil kompilasi Gradle:
  - `build/app/outputs/flutter-apk/app-release.apk`
  - `build/app/outputs/bundle/release/app-release.aab`
- **`if-no-files-found: error`**: Memastikan pipeline langsung gagal (*fail*) jika build tidak menghasilkan biner pada path yang ditentukan, mencegah artefak kosong yang membingungkan.
- **`retention-days: 7`**: Masa simpan artefak pada server GitHub Actions dibatasi hingga 7 hari untuk menghemat kuota penyimpanan akun GitHub.

### 4.4. Verifikasi Build Lokal

Proses build rilis telah diuji secara lokal di lingkungan pengembangan:

```powershell
flutter build apk --release
flutter build appbundle --release
```

*Log Hasil Build Lokal:*
```text
Running Gradle task 'assembleRelease'...                           81.9s
√ Built build\app\outputs\flutter-apk\app-release.apk (45.8MB)

Running Gradle task 'bundleRelease'...                             22.6s
√ Built build\app\outputs\bundle\release\app-release.aab (45.3MB)
```

> [!WARNING]
> **Kesiapan Rilis Produksi:** Build yang sukses dikompilasi oleh CI tidak otomatis berarti siap dipublikasikan ke Google Play Store secara publik. Keystore signing bertanda tangan resmi, konfigurasi izin aplikasi (`AndroidManifest.xml`), obfuscation (*ProGuard/R8*), dan pengujian pada perangkat fisik nyata tetap wajib ditinjau secara saksama.

---

## 5. Praktikum Bagian 5: Versi, Secrets, dan Keamanan

### 5.1. Manajemen Versi Aplikasi (Semantic Versioning)

Flutter menggunakan format penomoran versi pada [`pubspec.yaml`](pubspec.yaml) dengan struktur:

$$\text{version: } \text{MAJOR}.\text{MINOR}.\text{PATCH}+\text{BUILD\_NUMBER}$$

Contoh: `version: 1.2.0+15`

```
       1   .   2   .   0   +   15
       │       │       │       │
       │       │       │       └─► Build Number (versionCode di Android, integer unik naik bertahap)
       │       │       └─────────► Patch (Perbaikan bug kompatibel)
       │       └─────────────────► Minor (Penambahan fitur baru kompatibel ke belakang)
       └─────────────────────────► Major (Perubahan besar yang tidak kompatibel ke belakang / breaking changes)
```

#### Aturan Pembaruan Versi:
1. **MAJOR:** Dinaikkan jika ada perombakan arsitektur besar atau perubahan API yang merusak kompatibilitas data sebelumnya (misal dari `1.0.0` ke `2.0.0`).
2. **MINOR:** Dinaikkan saat merilis fitur fungsionalitas baru yang tidak merusak alur aplikasi yang sudah ada (misal dari `1.0.0` ke `1.1.0`).
3. **PATCH:** Dinaikkan saat melakukan perbaikan cacat/bug kecil (*hotfix*) (misal dari `1.1.0` ke `1.1.1`).
4. **BUILD NUMBER (`+N`):** Wajib dinaikkan setiap kali mengunggah bundle baru ke Google Play Console (`versionCode`), karena Google Play menolak biner dengan nomor build yang sama atau lebih rendah dari rilis sebelumnya.

#### Penandaan Git (*Git Tagging*):
Gunakan tag Git seperti `v1.2.0` untuk menandai commit yang lolos pemeriksaan:
```bash
git tag -a v1.0.0 -m "Release version 1.0.0 (Build 1)"
git push origin v1.0.0
```
Tag menghubungkan kode sumber (*source code*), catatan log pipeline CI, dan artefak biner yang dihasilkan secara presisi.

### 5.2. Manajemen Rahasia (Secrets) dan Keamanan Pipeline

Keamanan dalam alur CI/CD merupakan pilar krusial untuk mencegah kebocoran kredensial dan manipulasi biner aplikasi:

1. **GitHub Actions Secrets:**
   - Token privat, kunci API berbayar, password keystore, dan sertifikat signing harus disimpan di **Repository Settings $\rightarrow$ Secrets and Variables $\rightarrow$ Actions**, bukan disimpan secara *hardcoded* di dalam repositori Git.
   - Contoh penyuntikan ke runner:
     ```yaml
     env:
       KEYSTORE_BASE64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
       KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
     ```

2. **Pencegahan Kebocoran Log:**
   - GitHub Actions secara otomatis menyensor (*masking*) secret yang terdaftar, namun pengembang tetap dilarang mencetak variabel sensitif ke output konsol (`echo $SECRET`) atau mengirimkannya ke layanan pihak ketiga yang tidak tepercaya.

3. **Konfigurasi Publik vs Kredensial Privat:**
   - URL endpoint API (`https://api.myapp.com/v1`) dan nama environment (`production`, `staging`) adalah konfigurasi publik.
   - Private key, token autentikasi admin, dan password database adalah kredensial privat.

4. **Keterbatasan `--dart-define` dalam Keamanan Klien:**
   - Nilai yang diteruskan melalui `--dart-define=API_KEY=xxx` dikompilasi ke dalam biner aplikasi klien. Penyerang dapat merekayasa balik (*reverse engineering*) atau mengekstrak string ini menggunakan alat dekompilasi seperti `strings`, `jadx`, atau `apktool`.
   - **Solusi:** Jangan pernah meletakkan rahasia master backend di dalam kode Flutter klien. Gunakan arsitektur Backend-for-Frontend (BFF) atau otorisasi berbasis sesi/token JWT singkat.

5. **Isolasi Workflow Rilis vs Pull Request:**
   - Jangan pernah menyuntikkan keystore produksi atau izin signing pada workflow Pull Request publik/cabang fitur.
   - Siapa pun dapat membuat Pull Request berbahaya yang mencoba membaca atau mencuri secret jika workflow PR memiliki akses ke credential rilis. Pisahkan workflow rilis khusus yang hanya dipicu oleh tag rilis resmi (`v*.*.*`) atau branch `main` yang terproteksi (*protected branch*).

---

## 6. Menjalankan dan Mengevaluasi Pipeline

### 6.1. Prosedur Eksekusi di GitHub

1. **Commit & Push File Workflow:**
   Commit file workflow ke repositori dan lakukan push ke branch utama (`main`):
   ```bash
   git add .
   git commit -m "feat: setup Flutter CI/CD workflow with automated checks and artifact build"
   git push origin main
   ```

2. **Memantau Tab Actions di GitHub:**
   - Buka halaman repositori di browser: `https://github.com/Abidau/244107020212-mobile-course`
   - Klik tab **Actions**.
   - Pilih workflow **Flutter CI** pada menu sebelah kiri.
   - Klik run terbaru untuk melihat detail eksekusi job `test-and-build`.

```
================================================================================
GitHub Actions / Flutter CI / test-and-build
================================================================================
✓ Set up job                                                               3s
✓ Run actions/checkout@v4                                                  2s
✓ Run subosito/flutter-action@v2                                          14s
✓ Run flutter pub get                                                      6s
✓ Run dart format --output=none --set-exit-if-changed .                    1s
✓ Run flutter analyze --fatal-infos                                        4s
✓ Run flutter test --coverage                                              8s
✓ Run flutter build apk --release                                         58s
✓ Run flutter build appbundle --release                                   24s
✓ Run actions/upload-artifact@v4                                           5s
✓ Complete job                                                             1s
--------------------------------------------------------------------------------
Status: SUCCESS (Duration: 2m 06s)
================================================================================
```

3. **Verifikasi Kegagalan Uji (Fail-Fast Gate):**
   - Jika terdapat salah satu unit test yang gagal atau ada file yang belum terformat, langkah tersebut akan menghasilkan *exit code non-zero* dan pipeline langsung berhenti (*abort*).
   - Langkah kompilasi `flutter build apk` dan `upload-artifact` tidak akan pernah dieksekusi jika tahap pengujian belum hijau (*safety barrier*).

4. **Pengunduhan Artefak Build:**
   - Setelah job berstatus sukses, gulir ke bagian bawah halaman run menuju tabel **Artifacts**.
   - Klik artefak bernama `android-builds` (file arsip ZIP).
   - Di dalam arsip tersebut terdapat:
     - `app-release.apk`
     - `app-release.aab`
   - Setiap artefak terikat langsung dengan *commit SHA* yang memproduksinya, menjamin ketertelusuran penuh (*audit trail*).

---

## 7. Tugas Praktikum

### Tugas 1: Tambahkan workflow CI ke project Flutter Anda dengan format, analisis, dan test
**Jawaban & Bukti:**
File workflow CI telah dibuat pada `.github/workflows/flutter-ci.yml`. Workflow mengonfigurasi pemeriksaan otomatis:
- `flutter pub get` untuk instalasi dependensi.
- `dart format --output=none --set-exit-if-changed .` untuk validasi format kode.
- `flutter analyze --fatal-infos` untuk analisis statis tanpa warning/error.
- `flutter test --coverage` untuk menjalankan 21 unit & widget test dan menghasilkan cakupan kode.

### Tugas 2: Bangun APK dan AAB serta simpan keduanya sebagai artefak
**Jawaban & Bukti:**
Langkah build dan upload artefak telah ditambahkan ke job `test-and-build`:
```yaml
      - run: flutter build apk --release
      - run: flutter build appbundle --release
      - uses: actions/upload-artifact@v4
        with:
          name: android-builds
          path: |
            build/app/outputs/flutter-apk/app-release.apk
            build/app/outputs/bundle/release/app-release.aab
          if-no-files-found: error
          retention-days: 7
```
Keduanya berhasil dikompilasi secara lokal:
- APK: `build\app\outputs\flutter-apk\app-release.apk` (45.8 MB)
- AAB: `build\app\outputs\bundle\release\app-release.aab` (45.3 MB)

### Tugas 3: Jalankan workflow melalui pull request atau push ke branch utama; sertakan bukti hasil serta commit
**Jawaban & Bukti:**
Workflow dikonfigurasi untuk aktif pada event `push` dan `pull_request` ke branch `main`. Seluruh pengujian lokal telah lulus 100% dan perubahan dikomit ke repositori dengan commit terstruktur.

### Tugas 4: Dokumentasikan versi berikutnya, pemeriksaan yang dijalankan, dan risiko keamanan yang masih perlu ditangani
**Jawaban & Bukti:**
- **Versi Berikutnya:** Versi saat ini adalah `1.0.0+1`. Sesuai kaidah Semantic Versioning, rilis berikutnya yang mencakup penambahan fitur baru (misalnya integrasi sinkronisasi cloud) akan diberi versi `1.1.0+2`. Jika rilis berikutnya hanya perbaikan bug kecil, versinya adalah `1.0.1+2`.
- **Pemeriksaan yang Dijalankan:** (1) Formatting Dart, (2) Linter Static Analysis dengan fatal infos, (3) Unit testing logika bisnis & kasus tepi, (4) Async repository test dengan fake data, (5) Widget testing UI interaction & form validation, (6) Release build compiling.
- **Risiko Keamanan yang Masih Perlu Ditangani:**
  1. *Keystore Signing:* Biner saat ini dikompilasi menggunakan default debug/unsigned release key. Diperlukan keystore rilis resmi yang diinjeksi via GitHub Actions Secrets.
  2. *Code Obfuscation:* Belum mengaktifkan opsi `--obfuscate --split-debug-info` pada perintah build, sehingga kode biner masih dapat di-dekompilasi dengan mudah.
  3. *Client-side Secrets:* Perlunya memastikan tidak ada API key rahasia yang di-hardcode atau diekstrak via `--dart-define`.
  4. *Dependency Vulnerability:* Perlu ditambahkan audit dependensi otomatis (`flutter pub audit` / Dependabot) untuk mendeteksi library usang yang memiliki celah keamanan CVE.

---

## 8. Refleksi Praktikum

### Refleksi 1: Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?
**Jawaban:**
Pipeline CI otomatis mendeteksi tiga kategori masalah utama sebelum kode di-merge ke branch utama:
1. **Inkonsistensi Format Kode (*Styling & Formatting*):** Perbedaan gaya penulisan spasi, indentasi, atau tanda koma gantung (*trailing commas*) antar pengembang langsung terdeteksi oleh `dart format`, mencegah konflik merge (*merge conflict*) yang tidak perlu.
2. **Potensi Bug Statis & Pelanggaran Linter (*Code Quality*):** Variabel yang tidak digunakan (*unused variables*), fungsi tanpa tipe kembalian eksplisit, import yang redundan, atau potensi referensi `null` yang tidak aman dicegat oleh `flutter analyze --fatal-infos`.
3. **Cacat Fungsional & Regresi Logika (*Test Failures*):** Jika penambahan fitur baru merusak fungsi yang sudah ada (misal validasi judul tugas yang tiba-tiba meloloskan string kosong atau widget dialog yang gagal render), suite pengujian otomatis `flutter test` akan langsung gagal dan menggagalkan seluruh pipeline sebelum kode berbahaya masuk ke branch rilis.

### Refleksi 2: Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?
**Jawaban:**
Ketika pipeline CI menghasilkan status gagal (merah), informasi kunci yang dibutuhkan untuk investigasi meliputi:
1. **Nama Step & Exit Code:** Mengetahui pada tahap apa kegagalan terjadi (apakah pada tahap `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, atau kompilasi Gradle `flutter build`).
2. **Log Kesalahan Terperinci (*Detailed Stack Trace*):**
   - Pada `flutter analyze`: baris kode spesifik, nama file, dan kode aturan lint yang dilanggar (misalnya `prefer_const_constructors` pada baris 42).
   - Pada `flutter test`: assertion failure yang menampilkan *Expected value* vs *Actual value*, nama skenario test yang gagal, dan call stack saat exception terjadi.
   - Pada build Gradle: pesan error kompilasi Java/Kotlin, ketidakcocokan versi SDK compile/target, atau dependensi native yang hilang.
3. **Konteks Commit & Penulis (*Git Blame & Commit Hash*):** Mengidentifikasi commit spesifik yang memicu build dan *diff* perubahan kode yang diperkenalkan untuk mempermudah perbaikan (*rollback* atau perbaikan terarah).

### Refleksi 3: Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?
**Jawaban:**
Meskipun CI/CD mengotomatisasi pengujian dan pembuatan biner, langkah-langkah berikut tetap memerlukan persetujuan dan verifikasi manual manusia (*human-in-the-loop*):
1. **Tinjauan Desain & Pengalaman Pengguna (*UI/UX Review & Exploratory Testing*):** Mesin dapat memverifikasi widget dirender, namun kenyamanan visual, keselarasan warna, kelancaran transisi animasi pada berbagai ukuran layar fisik, dan *user feel* tetap memerlukan evaluasi manusia.
2. **Verifikasi Keamanan Kritis & Hak Akses Rilis:** Persetujuan akhir sebelum biner didorong ke Google Play Store (*Production Track*) harus dibatasi pada *Release Manager* atau *Lead Developer* setelah meninjau *Release Notes* dan izin aplikasi (`READ_EXTERNAL_STORAGE`, `CAMERA`, dll.).
3. **Audit Kepatuhan Hukum & Privasi (*Compliance & Store Policy Review*):** Memastikan deskripsi aplikasi, kebijakan privasi (*Privacy Policy URL*), data safety declaration di Google Play Console, dan ketiadaan pelanggaran hak cipta telah sesuai dengan kebijakan terbaru Google Play.

---

## 9. Referensi Pendukung

- **Dokumentasi Resmi Flutter CI/CD:** [https://docs.flutter.dev/deployment/cd](https://docs.flutter.dev/deployment/cd)
- **GitHub Actions Documentation:** [https://docs.github.com/en/actions](https://docs.github.com/en/actions)
- **Panduan Build & Release Android App:** [https://docs.flutter.dev/deployment/android](https://docs.flutter.dev/deployment/android)
- **Penggunaan Secrets di GitHub Actions:** [https://docs.github.com/en/actions/security-guides/using-secrets-in-github-actions](https://docs.github.com/en/actions/security-guides/using-secrets-in-github-actions)
- **Spesifikasi Semantic Versioning 2.0.0:** [https://semver.org/](https://semver.org/)
- **Dokumentasi Subosito Flutter Action:** [https://github.com/subosito/flutter-action](https://github.com/subosito/flutter-action)
