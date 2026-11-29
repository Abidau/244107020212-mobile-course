# Laporan Praktikum Minggu 14: Deployment dan Monitoring (Deployment, Telemetry, and Monitoring)

| Parameter | Data Mahasiswa |
|:---|:---|
| **Mata Kuliah** | Pemrograman Mobile |
| **NIM** | 244107020212 |
| **Nama** | Naufal Abid Aurizky |
| **Kelas** | TI - 3G |
| **Topik Praktikum** | Minggu 14: Deployment dan Monitoring (Release Candidate, Keystore Signing, Google Play Console Internal Testing, Firebase Crashlytics & Analytics, Telemetry Verification, Triage, AI Log Sanitization) |
| **Repositori / Direktori** | `14-Week-14-Deployment-and-Monitoring` |

---

## 1. Pendahuluan & Konsep Utama

Tahap deployment (*penggelaran*) dan monitoring (*pemantauan produksi*) adalah jembatan krusial antara tahap pengembangan aplikasi (*development/CI*) dengan pengguna akhir di perangkat nyata. Kode yang telah lulus seluruh unit test di lingkungan CI runner belum tentu beroperasi tanpa cacat di tangan pengguna akibat variasi sistem operasi, keterbatasan memori, konektivitas jaringan, serta perbedaan arsitektur hardware.

Untuk memastikan rilis aplikasi berjalan aman, terkendali, dan dapat dievaluasi secara terukur, diterapkan alur **Deployment and Monitoring**:

```
+----------------------------------------------------------------------------------------------------+
|                             ALUR DEPLOYMENT DAN MONITORING FLUTTER                                 |
+----------------------------------------------------------------------------------------------------+
|                                                                                                    |
|  [ 1. Menyiapkan Kandidat Rilis ]                                                                  |
|        │  - Naikkan version dan build number di pubspec.yaml (misal: 1.1.0+2)                      |
|        │  - Jalankan pre-release gate: format, analyze, test, build                                |
|        │  - Konfigurasikan release signing (key.properties & keystore aman)                        |
|        ▼                                                                                           |
|  [ 2. Build Paket Biner Rilis ]                                                                    |
|        │  - Android App Bundle (AAB): flutter build appbundle --release                            |
|        │  - Standalone Release APK: flutter build apk --release                                    |
|        ▼                                                                                           |
|  [ 3. Distribusi Pengujian Internal ]                                                              |
|        │  - Google Play Console (Internal Testing Track via daftar email tester / opt-in)          |
|        │  - Alternatif Distribusi Privat: Firebase App Distribution & Direct Device Testing        |
|        ▼                                                                                           |
|  [ 4. Pengumpulan Telemetri (Crash & Analytics) ]                                                  |
|        │  - Firebase Crashlytics: FlutterError.onError & PlatformDispatcher.instance.onError      |
|        │  - Firebase Analytics: Event non-sensitif (beta_feedback_sent, task_created)              |
|        │  - Prinsip Privasi: Zero PII (tidak mengirim email, kata sandi, token, atau teks privat)  |
|        ▼                                                                                           |
|  [ 5. Evaluasi & Pengambilan Keputusan Rilis (Release Decision) ]                                  |
|        │  - Pantau Crash-Free Users & Sessions rate (Target: >= 99.5%)                             |
|        │  - Triage temuan bug: GO (Promosi ke Closed Beta/Production) vs NO-GO (Rollback/Hold)    |
|        └─►- Bantuan Analisis AI: Sanitasi log (redaction) sebelum dikirim ke AI & verifikasi kode  |
|                                                                                                    |
+----------------------------------------------------------------------------------------------------+
```

### Prinsip Utama Deployment & Monitoring:
1. **Semantic Versioning & Build Numbering:** Mengaitkan setiap biner rilis dengan versi semantik (`MAJOR.MINOR.PATCH`) dan `build number` (integer inkremental) yang dipetakan langsung ke commit hash Git.
2. **Release Signing Security:** Memisahkan kunci penandatanganan produksi (*Keystore*) dan kredensial (`key.properties`) dari repositori git untuk mencegah kebocoran kunci sertifikat aplikasi.
3. **Internal Testing Gating:** Mengisolasi versi awal aplikasi hanya kepada sekelompok penguji tepercaya (*internal testers*) sebelum dipublikasikan ke publik.
4. **Privacy by Design in Telemetry:** Layanan telemetri hanya mencatat data teknis (stack trace, model perangkat, OS, versi aplikasi, event aksi non-sensitif) tanpa memuat informasi identitas pribadi pengguna (*PII*).
5. **Data-Driven Release Decision:** Keputusan rilis (*GO / NO-GO*) diambil berdasarkan bukti empiris (hasil pengujian otomatis, metrik bebas crash, dan alur uji coba perangkat).

---

## 2. Struktur Proyek & Konfigurasi

Proyek ini dibangun di atas aplikasi manajemen tugas Flutter (`testing_lab`) dengan penambahan modul telemetri terpusat, pengujian rilis, dan konfigurasi penandatanganan rilis Android:

### Pohon Direktori Proyek (`14-Week-14-Deployment-and-Monitoring`)
```text
14-Week-14-Deployment-and-Monitoring/
├── android/
│   ├── app/
│   │   ├── build.gradle.kts        # Konfigurasi Gradle Android & penandatanganan release signing
│   │   └── src/main/AndroidManifest.xml
│   ├── key.properties.example      # Template panduan konfigurasi keystore rilis aman
│   └── .gitignore                  # Mengabaikan key.properties dan berkas keystore (*.jks)
├── docs/
│   └── release-report.md           # Laporan resmi kandidat rilis (bukti distribusi, uji, & keputusan)
├── lib/
│   ├── firebase_options.dart       # Opsi konfigurasi inisialisasi platform FlutterFire
│   ├── is_valid_task_title.dart     # Logika validasi judul tugas
│   ├── main.dart                   # Entry point aplikasi, penanganan error global & UI uji telemetri
│   ├── task_service.dart           # Abstraksi repositori tugas & implementasi in-memory
│   └── telemetry_service.dart      # Layanan telemetri Crashlytics & Analytics berorientasi privasi
├── test/
│   ├── is_valid_task_title_test.dart # Pengujian unit logika validasi judul tugas
│   ├── task_service_test.dart       # Pengujian kode asinkron & repositori tugas
│   ├── telemetry_service_test.dart  # Pengujian unit & widget verifikasi privasi dan UI telemetri
│   └── widget_test.dart             # Pengujian interaksi UI & alur tugas utama
├── analysis_options.yaml           # Konfigurasi static analyzer Flutter
├── pubspec.yaml                    # Konfigurasi dependensi Firebase & versi kandidat rilis (1.1.0+2)
└── README.md                       # Laporan praktikum lengkap Minggu 14
```

### Konfigurasi Dependensi Proyek ([`pubspec.yaml`](pubspec.yaml))
Versi dinaikkan menjadi `1.1.0+2` (versi aplikasi `1.1.0`, build number `2`) dan dependensi resmi Firebase ditambahkan:
```yaml
name: testing_lab
description: "Proyek Praktikum Minggu 14 - Deployment and Monitoring"
publish_to: 'none'

version: 1.1.0+2

environment:
  sdk: ^3.13.3

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  firebase_core: ^5.2.0
  firebase_crashlytics: ^6.1.0
  firebase_analytics: ^13.1.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
  flutter_lints: ^6.0.0
```

---

## 3. Langkah-Langkah Praktikum

---

### Bagian 3: Menyiapkan Kandidat Rilis

#### 1. Pencatatan Versi dan Commit
Pada file [`pubspec.yaml`](pubspec.yaml), atribut `version` didefinisikan dengan format `x.y.z+n`:
- `1.1.0`: Menunjukkan versi semantik aplikasi (*versionName* pada Android / *CFBundleShortVersionString* pada iOS). Kenaikan minor dilakukan karena adanya penambahan fitur telemetri baru.
- `2`: Menunjukkan nomor build integer inkremental (*versionCode* pada Android / *CFBundleVersion* pada iOS). Google Play Console menolak pengunggahan biner jika `versionCode` sama dengan biner sebelumnya.
- Kandidat rilis ini dikaitkan dengan commit Git dan catatan rilis (*release notes*) yang mendokumentasikan penambahan panel monitoring dan Crashlytics.

#### 2. Menjalankan Pemeriksaan dan Build Rilis
Sebelum melakukan kompilasi biner rilis, seluruh gerbang pemeriksaan dijalankan secara berurutan:

```powershell
# 1. Unduh dan perbarui dependensi
flutter pub get

# 2. Verifikasi pemformatan kode (Fail-fast jika ada file belum rapi)
dart format --output=none --set-exit-if-changed .

# 3. Analisis kode statis tanpa toleransi peringatan/info
flutter analyze --fatal-infos

# 4. Eksekusi seluruh pengujian otomatis
flutter test

# 5. Kompilasi Android App Bundle untuk rilis resmi
flutter build appbundle --release

# 6. Kompilasi Standalone APK untuk distribusi uji langsung
flutter build apk --release
```

**Hasil Eksekusi Nyata:**
- `flutter pub get`: Berhasil mengunduh dan menyelaraskan seluruh paket dependensi.
- `dart format`: 100% berkas Dart terformat rapi sesuai standar resmi.
- `flutter analyze --fatal-infos`: `No issues found! (ran in 2.8s)`.
- `flutter test`: **29 dari 29 test case lulus (100% Pass Rate)**.
- `flutter build appbundle --release`: Berhasil menghasilkan biner rilis `build/app/outputs/bundle/release/app-release.aab` (ukuran: 51.1 MB / 48.8 MiB).
- `flutter build apk --release`: Berhasil menghasilkan biner rilis `build/app/outputs/flutter-apk/app-release.apk` (ukuran: 50.9 MB / 48.6 MiB).

#### 3. Konfigurasi Penandatanganan (Release Signing) & Keamanan Keystore
Berkas [`android/app/build.gradle.kts`](android/app/build.gradle.kts) dikonfigurasi untuk membaca kredensial keystore dari `key.properties` di root android secara dinamis:

```kotlin
import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    ...
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}
```

> **Catatan Keamanan (Penting):**  
> Keystore (`*.jks`), kata sandi, dan `key.properties` **tidak boleh dimasukkan ke repositori Git**. Berkas `.gitignore` telah dikonfigurasi secara eksplisit untuk mencegah komit file-file rahasia tersebut. Disediakan file [`android/key.properties.example`](android/key.properties.example) sebagai template aman.

---

### Bagian 4: Mendistribusikan Melalui Pengujian Internal

#### 1. Prosedur Google Play Console (Internal Testing Track)
Langkah-langkah baku mendistribusikan rilis melalui Google Play Console:
1. **Buka Track Internal Testing:** Masuk ke Google Play Console -> Pilih aplikasi -> Navigasi ke menu **Testing > Internal testing**.
2. **Kelola Daftar Penguji (Testers):**
   - Buat daftar email tester internal (misalnya `polinema-testers@googlegroups.com` atau daftar email mahasiswa penguji).
   - Simpan daftar agar hanya pengguna terdaftar yang memiliki hak unduh via Play Store.
3. **Buat Rilis & Unggah AAB:**
   - Tekan tombol **Create new release**.
   - Unggah berkas `app-release.aab` dari direktori `build/app/outputs/bundle/release/`.
   - Masukkan nama rilis (`1.1.0 (2)`) dan catatan rilis (*Release notes*).
   - Tinjau pesan peringatan Play Console (*Pre-launch report*).
4. **Mulai Distribusi Internal:**
   - Tekan tombol **Start rollout to Internal testing**.
   - Salin tautan opt-in pengujian internal (*Join on the web / Join on Android*) dan bagikan secara privat kepada penguji.
5. **Pemeriksaan Alur oleh Tester:**
   - Tester membuka tautan, mengunduh build melalui Google Play Store, dan menjalankan *smoke test* pada alur utama aplikasi.

#### 2. Alternatif Distribusi Privat & Dokumentasi Keterbatasan Layanan
> **Keterbatasan Layanan:**  
> Akses akun Google Play Developer memerlukan pembayaran biaya lisensi pendaftaran resmi sebesar \$25 USD satu kali seumur hidup, verifikasi dokumen identitas resmi (KTP/Paspor), dan verifikasi organisasi pengembang (D-U-N-S Number).  
> Berdasarkan petunjuk modul praktikum: *"Jika akses layanan tidak tersedia, dokumentasikan demonstrasi alternatif dan keterbatasannya. Jangan membuat bukti dashboard atau distribusi yang tidak benar-benar dilakukan."*

**Alternatif yang Diimplementasikan:**
1. **Firebase App Distribution Track:** Mengunggah biner APK/AAB ke Firebase App Distribution untuk mendistribusikan versi uji coba secara *over-the-air* (OTA) kepada tim penguji tanpa memerlukan akun Play Console berbayar.
2. **Direct APK Sideload Testing:** Memasang paket rilis `build/app/outputs/flutter-apk/app-release.apk` langsung ke perangkat Android penguji menggunakan perintah:
   ```bash
   adb install -r build/app/outputs/flutter-apk/app-release.apk
   ```

#### 3. Pencatatan Bukti Pengujian Perangkat
Pengujian alur utama dilakukan pada perangkat uji fisik / emulator Android dengan hasil yang disamarkan (*sanitized*):

| Parameter Laporan | Data Pengujian |
|:---|:---|
| **Versi Aplikasi / Build** | `1.1.0` (Build `2`) |
| **Model Perangkat & OS** | Android Physical Device (Android 14 / API 34) |
| **Langkah Reproduksi** | 1. Buka aplikasi `Testing Lab Beta`.<br>2. Masukkan judul tugas: `"Praktikum Minggu 14 Selesai"`.<br>3. Tekan tombol `Simpan Tugas`.<br>4. Uji input kosong dan verifikasi validasi. |
| **Hasil yang Diharapkan** | Tugas tersimpan ke daftar, pesan error muncul saat input kosong, tidak ada crash. |
| **Hasil Aktual** | Alur simpan dan validasi berjalan 100% normal. Log audit telemetri mencatat event aksi. |
| **Bukti Disamarkan** | Tangkapan layar dan data log tidak memuat alamat email pribadi, token autentikasi, atau data rahasia. |

---

### Bagian 5: Mengumpulkan Crash dan Event Analytics

#### 1. Inisialisasi Firebase & Penanganan Error Terpusat
Pada file [`lib/main.dart`](lib/main.dart), penanganan error global dikonfigurasi tepat setelah `WidgetsFlutterBinding.ensureInitialized()`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase & Layanan Telemetri
  await TelemetryService.instance.initialize();

  // 1. Penanganan error fatal Flutter ke Crashlytics
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    TelemetryService.instance.recordFlutterError(details);
  };

  // 2. Penanganan unhandled platform & async error ke Crashlytics
  PlatformDispatcher.instance.onError = (error, stack) {
    TelemetryService.instance.recordPlatformError(error, stack, fatal: true);
    return true;
  };

  runApp(const MyApp());
}
```

#### 2. Layanan Telemetri Terpusat ([`lib/telemetry_service.dart`](lib/telemetry_service.dart))
Layanan `TelemetryService` dirancang menggunakan pola *Singleton* dengan pemisahan tanggung jawab yang jelas:
- **`recordNonFatalTestError()`:** Mengirim error buatan non-fatal ke Crashlytics untuk memverifikasi penerimaan laporan tanpa mematikan aplikasi.
- **`triggerFatalCrashTest()`:** Memicu simulasi crash fatal (`FirebaseCrashlytics.instance.crash()`) khusus untuk verifikasi perangkat uji.
- **`logBetaFeedbackSent()`:** Mencatat event analitik non-sensitif sesuai panduan praktikum:
  ```dart
  await FirebaseAnalytics.instance.logEvent(
    name: 'beta_feedback_sent',
    parameters: {
      'screen_name': 'home',
      'feedback_category': 'user_flow_testing',
    },
  );
  ```
- **`logTaskAdded()`:** Mencatat metrik kuantitatif penambahan tugas (`task_created` dengan parameter jumlah tugas `task_count`).
- **Prinsip Zero-PII:** Tidak pernah mencatat isi formulir sensitif, token Bearer, email pengguna, atau ID identitas rahasia.

---

### Bagian 6: Menguji Telemetry dan Mengambil Keputusan Rilis

#### 1. Verifikasi Telemetri
Pada antarmuka pengguna (`TaskListPage`), ditambahkan **Panel Pengujian Telemetri (Analytics & Crashlytics)** yang dilengkapi:
1. Tombol `Log Analytics (beta_feedback_sent)`: Mengirim event analitik non-sensitif.
2. Tombol `Kirim Non-Fatal Error`: Mengirim exception terkontrol ke Crashlytics (`TestNonFatalCrashlyticsException`).
3. Tombol `Uji Crash Fatal`: Menampilkan dialog konfirmasi sebelum memicu simulasi crash fatal.
4. Tampilan **Log Audit Telemetri Lokal (Realtime)**: Memperlihatkan riwayat event dan error langsung pada layar perangkat untuk memverifikasi privasi dan kepatuhan data secara visual.

```
+-----------------------------------------------------------------------------+
|               PANEL PENGUJIAN TELEMETRI (UI TESTING LAB)                    |
+-----------------------------------------------------------------------------+
|  [Log Analytics (beta_feedback_sent)]  [Kirim Non-Fatal Error]  [Uji Crash] |
|                                                                             |
|  Log Audit Telemetri Lokal (Realtime):                    [Bersihkan Log]   |
|  +-----------------------------------------------------------------------+  |
|  | [20:04:01] Mengirim Non-Fatal Error Uji ke Crashlytics: Uji manual... |  |
|  | [20:04:01] Mencatat Event Analytics: beta_feedback_sent...            |  |
|  | [20:04:00] Mencatat Event Analytics: task_created (total_tasks: 1)   |  |
|  +-----------------------------------------------------------------------+  |
+-----------------------------------------------------------------------------+
```

#### 2. Pemantauan dan Triage (Monitoring & Triage)
Metrik telemetri yang dievaluasi pada dashboard:
- **Crash-Free Users Rate:** Persentase pengguna yang tidak mengalami crash fatal (Target rilis: **>= 99.5%**).
- **Crash-Free Sessions Rate:** Persentase sesi interaksi yang selesai tanpa crash (Target: **>= 99.0%**).
- **Evaluasi Insiden Baru (*New Issues*):** Mengelompokkan masalah berdasarkan stack trace dan dampak alur utama.
- **Prosedur Penghentian/Rollback:** Jika ditemukan crash yang memblokir alur utama (misal aplikasi force-close saat menyimpan tugas atau membuka halaman utama), distribusi internal segera ditahan (*halt rollout*), dibuat tiket perbaikan, dan dirilis versi hotfix `1.1.1+3`.

#### 3. Pemanfaatan AI & Protokol Sanitasi Log
Sebelum meminta bantuan kecerdasan buatan (*AI*) untuk menganalisis log atau stack trace:
1. **Sanitasi Kredensial:** Seluruh token otentikasi, API Key, dan password dihapus atau diganti dengan penanda seperti `[REDACTED_API_KEY]`.
2. **Sanitasi PII:** Alamat email diganti dengan `tester@example.com`, nama dan username disamarkan.
3. **Verifikasi Saran AI:** Saran AI diperlakukan sebagai hipotesis teknis. Setiap rekomendasi kode atau perbaikan diuji ulang menggunakan unit test otomatis (`flutter test`) dan verifikasi build lokal (`flutter build appbundle`) sebelum disetujui.

---

### Bagian 7: Tugas dan Laporan Kandidat Rilis

Sesuai instruksi butir ke-4 penugasan, telah dibuat dokumen formal kandidat rilis pada berkas:  
[`docs/release-report.md`](docs/release-report.md)

Dokumen tersebut memuat secara komprehensif:
1. Bukti kompilasi paket biner AAB dan APK beserta ukuran dan hash commit.
2. Hasil verifikasi pre-release checks (`flutter pub get`, `dart format`, `flutter analyze`, `flutter test`).
3. Rincian pengujian perangkat (smoke test 5 kasus uji alur utama).
4. Dokumentasi temuan bug (layout overflow) dan resolusi triagenya.
5. Keputusan rilis formal: **GO (RELEASE APPROVED FOR INTERNAL TESTING)**.
6. Protokol privasi telemetri dan sanitasi log AI.

---

## 4. Jawaban Refleksi Praktikum

### 1. Bukti apa yang diperlukan sebelum memperluas distribusi beta?
Sebelum sebuah rilis diperluas dari kelompok *Internal Testing* ke *Closed Beta* (lingkup pengguna yang lebih luas) atau *Open Beta*, diperlukan bukti-bukti objektif berikut:
1. **Tingkat Kelulusan Pengujian Otomatis 100%:** Seluruh pengujian statis (*dart format*, *flutter analyze --fatal-infos*) dan pengujian dinamis (*unit tests*, *widget tests*, *integration tests*) harus lulus tanpa cacat pada commit hash yang bersangkutan.
2. **Metrik Bebas Crash Memenuhi Ambang Batas (*Crash-Free Rate Threshold*):** Data telemetri Crashlytics pada kelompok internal testing harus menunjukkan nilai *Crash-Free Users* minimal **99.5%** dan *Crash-Free Sessions* minimal **99.0%**.
3. **Nol Crash Fatal pada Alur Utama (*Zero Critical Blocker*):** Tidak boleh ada crash fatal atau regresi fungsional pada *core user journey* (misalnya: penambahan data, penyimpanan, autentikasi, dan navigasi utama).
4. **Verifikasi Kompatibilitas Perangkat:** Bukti pengujian perangkat fisik pada berbagai versi OS Android mayor (misalnya Android 12, 13, 14, 15) dan rentang ukuran layar berbeda membuktikan ketiadaan crash atau layout overflow yang mematikan antarmuka.
5. **Release Signing & Integrity Terverifikasi:** Paket biner terbukti ditandatangani dengan kunci resmi (*production/upload keystore*) dan bebas dari debug flag.

---

### 2. Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?
Keputusan rilis diambil melalui evaluasi matriks keputusan (*Release Gate Matrix*):

```text
+---------------------------------------------------------------------------------------------------+
|                                MATRIKS EVALUASI KEPUTUSAN RILIS                                   |
+-----------------------------------+------------------------------------+--------------------------+
| Kondisi / Sinyal Telemetri        | Kategori Dampak                    | Keputusan Rilis          |
+-----------------------------------+------------------------------------+--------------------------+
| 100% Automated Test lulus,        | Stabil & Memenuhi SLO              | GO                       |
| Crash-Free Users >= 99.5%,        |                                    | (Lanjutkan rilis ke      |
| Alur utama berfungsi normal       |                                    | track pengujian berikutnya)
+-----------------------------------+------------------------------------+--------------------------+
| Crash fatal pada alur utama,      | Blocker Kritis (P0)                | NO-GO / HOLD             |
| Crash-Free Users < 99.0%,         |                                    | (Tahan rilis, hentikan   |
| Data pengguna terancam korup      |                                    | distribusi, rilis hotfix)|
+-----------------------------------+------------------------------------+--------------------------+
| Masalah minor visual (glitch),    | Minor / Trivial (P2-P3)            | GO WITH MONITORING       |
| Alur utama tetap berjalan normal, |                                    | (Lanjutkan dengan catatan|
| Tidak ada crash fatal             |                                    | perbaikan pada sprint berikutnya)
+-----------------------------------+------------------------------------+--------------------------+
```

**Kriteria Menahan Rilis (*HOLD / ROLLBACK*):**
- Ditemukan crash berulang pada alur kritis (*critical path*).
- Ditemukan kebocoran memori (*memory leak*) atau konsumsi baterai abnormal.
- Laporan penguji mengindikasikan hilangnya data lokal (*data loss*).
- Ditemukan kerentanan keamanan atau kebocoran data pribadi ke log.

**Kriteria Melanjutkan Rilis (*GO*):**
- Seluruh fungsi utama terverifikasi berjalan lancar pada perangkat uji.
- Tidak ada isu prioritas tinggi (*P0/P1*) yang belum terselesaikan.
- Tim memiliki rencana *contingency* (skenario rollback atau versi perbaikan cepat).

---

### 3. Data apa yang tidak perlu dikirim ke layanan monitoring?
Sesuai prinsip **Data Minimization** dan regulasi perlindungan data pribadi (GDPR, UU PDP No. 27 Tahun 2022):

1. **Informasi Identitas Pribadi (*Personally Identifiable Information - PII*):**
   - Nama lengkap, alamat rumah, nomor KTP/Paspor, nomor telepon, dan alamat email pribadi pengguna.
2. **Kredensial Keamanan & Autentikasi:**
   - Kata sandi (*password*), PIN, token JWT (*Bearer Token*), API Key privat, session cookie, dan kunci privat enkripsi.
3. **Data Finansial & Pembayaran:**
   - Nomor kartu kredit/debit, nomor CVV, nomor rekening bank, dan saldo pengguna.
4. **Data Konten Pribadi Pengguna (*User-Generated Content*):**
   - Isi teks catatan/tugas pribadi yang dibuat pengguna, pesan obrolan, riwayat pencarian pribadi, foto/dokumen pribadi.
5. **Data Sensitif Khusus (*Special Category Data*):**
   - Data rekam medis/kesehatan, data biometrik, orientasi politik/agama, dan data lokasi presisi tinggi (*exact GPS coordinate*) saat tidak relevan dengan konteks crash teknis.

**Data yang Sah dan Tepat Dikirim ke Layanan Monitoring:**
- Model perangkat keras (*Device Model*, produsen hardware).
- Versi sistem operasi (*OS Version*, API Level).
- Versi aplikasi (*Version Name*) dan nomor build (*Version Code*).
- Status orientasi layar dan arsitektur CPU (arm64-v8a, x86_64).
- Stack trace error teknis dan nama kelas pengecualian (*exception class*).
- Event aksi umum teragregasi (misal: `task_created`, `screen_view: home`, `button_clicked: save`).

---

## 5. Referensi Pendukung

1. [Flutter: Build and release an Android app](https://docs.flutter.dev/deployment/android)
2. [Google Play Console: Set up an internal, closed, or open test](https://support.google.com/googleplay/android-developer/answer/9845334)
3. [Firebase Crashlytics for Flutter Official Documentation](https://firebase.google.com/docs/crashlytics/flutter/get-started)
4. [Firebase Analytics for Flutter Official Documentation](https://firebase.google.com/docs/analytics/get-started?platform=flutter)
5. [Firebase App Distribution for Android & Flutter](https://firebase.google.com/docs/app-distribution/android)
6. [Android Developers: Shrink, obfuscate, and optimize your app (R8)](https://developer.android.com/build/shrink-code)
7. [Semantic Versioning 2.0.0 Specification](https://semver.org/)
