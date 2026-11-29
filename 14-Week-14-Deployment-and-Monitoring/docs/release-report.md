# Laporan Kandidat Rilis (Release Candidate Report)
**Proyek:** Testing Lab Mobile Application  
**Versi Target:** `1.1.0` (Build Number: `2` / `1.1.0+2`)  
**Lingkungan:** Internal Testing Track / Beta Distribution  
**Tanggal:** 29 November 2026  
**Penyusun:** Naufal Abid Aurizky (NIM: 244107020212 - TI 3G)  

---

## 1. Ringkasan Eksekutif & Metadata Rilis

Dokumen ini disusun sebagai catatan formal kandidat rilis (*Release Candidate*) aplikasi Flutter `testing_lab` untuk rilis internal Minggu 14. Seluruh tahapan verifikasi kualitas, penyiapan penandatanganan aplikasi (*release signing*), build paket biner (*Android App Bundle* & *APK*), integrasi telemetri (*Firebase Crashlytics & Analytics*), serta evaluasi keputusan rilis (*Release Decision*) telah dilaksanakan.

### Ringkasan Metadata Rilis
| Komponen | Spesifikasi / Nilai |
|:---|:---|
| **Nama Aplikasi** | Testing Lab |
| **Package Name / Application ID** | `com.example.testing_lab` |
| **Versi Aplikasi (`versionName`)** | `1.1.0` |
| **Build Number (`versionCode`)** | `2` |
| **Spesifikasi `pubspec.yaml`** | `version: 1.1.0+2` |
| **Base Git Commit Hash** | `1bbd8f0` |
| **Target Track Distribusi** | Google Play Console (Internal Testing Track) / Firebase App Distribution |
| **Artefak Biner Utama** | `build/app/outputs/bundle/release/app-release.aab` (51.1 MB / 48.8 MiB) |
| **Artefak Biner Alternatif** | `build/app/outputs/flutter-apk/app-release.apk` (50.9 MB / 48.6 MiB) |
| **Status Keputusan Rilis** | **GO (SIAP DIDISTRIBUSIKAN KE TESTER INTERNAL)** |

---

## 2. Hasil Pemeriksaan Kualitas & Pre-Release Gates

Sebelum paket biner rilis dikompilasi, serangkaian pengujian otomatis (*automated quality gates*) dijalankan secara ketat:

```text
+--------------------------------------------------------------------------------------------------+
|                            HASIL PEMERIKSAAN KUALITAS KANDIDAT RILIS                             |
+--------------------------------------------------------------------------------------------------+
| 1. flutter pub get                  --> [PASSED] Resolusi 36 dependensi sukses                   |
| 2. dart format --set-exit-if-changed --> [PASSED] 100% berkas kode terformat sesuai standar Dart |
| 3. flutter analyze --fatal-infos    --> [PASSED] No issues found (0 error, 0 warning, 0 info)   |
| 4. flutter test                     --> [PASSED] 29/29 pengujian lulus (100% Success Rate)       |
| 5. flutter build appbundle --release--> [PASSED] Berkas app-release.aab berhasil dibuat          |
+--------------------------------------------------------------------------------------------------+
```

### Rincian Pengujian Otomatis (`flutter test`)
Pengujian mencakup 3 kelompok uji:
1. **Unit Testing (`is_valid_task_title_test.dart`):** Pengujian logika bisnis validasi judul tugas, pola AAA (*Arrange, Act, Assert*), serta *edge cases* (karakter khusus, spasi, batas panjang karakter).
2. **Asynchronous Testing (`task_service_test.dart`):** Pengujian abstraksi repositori dan *fake data source* secara asinkron.
3. **Widget & Telemetry Testing (`widget_test.dart` & `telemetry_service_test.dart`):** Pengujian visual rendering, interaksi penambahan tugas, pemicuan event analytics non-sensitif (`beta_feedback_sent`), pelaporan error non-fatal Crashlytics, serta verifikasi bahwa log tidak membocorkan PII/kredensial pengguna.

---

## 3. Konfigurasi Keamanan & Release Signing

Sesuai panduan resmi Flutter dan kaidah *Secure Mobile Development*:
1. **Pemisahan Kredensial:** Kredensial penandatanganan rilis dimuat secara dinamis melalui berkas `key.properties`.
2. **Pencegahan Kebocoran Kredensial:** Berkas `key.properties`, berkas keystore (`*.jks`, `*.keystore`), dan token kredensial telah didaftarkan pada `.gitignore` root dan `android/.gitignore`.
3. **Fallback Graceful:** File `android/app/build.gradle.kts` dikonfigurasi secara deklaratif menggunakan Kotlin DSL:
   ```kotlin
   val keystoreProperties = Properties()
   val keystorePropertiesFile = rootProject.file("key.properties")
   if (keystorePropertiesFile.exists()) {
       keystoreProperties.load(FileInputStream(keystorePropertiesFile))
   }
   
   signingConfigs {
       create("release") {
           keyAlias = keystoreProperties["keyAlias"] as String?
           keyPassword = keystoreProperties["keyPassword"] as String?
           storeFile = keystoreProperties["storeFile"]?.let { file(it) }
           storePassword = keystoreProperties["storePassword"] as String?
       }
   }
   ```
   Jika `key.properties` tidak ditemukan (misalnya pada runner CI publik), sistem secara aman beralih ke kunci debug sehingga build tidak gagal.

---

## 4. Distribusi Pengujian Internal (Internal Testing)

### 4.1 Prosedur Standar Google Play Console
1. **Pemilihan Aplikasi & Track:** Masuk ke Google Play Console -> Pilih aplikasi `Testing Lab` -> Masuk ke menu **Testing > Internal testing**.
2. **Daftar Tester:** Tambahkan daftar tester terverifikasi (misalnya: `tester-beta@polinema.ac.id`, `reviewer@polinema.ac.id`) atau hubungkan dengan Google Group khusus tim QA.
3. **Pembuatan Rilis:** 
   - Klik **Create new release**.
   - Unggah artefak biner: `app-release.aab`.
   - Masukkan nama rilis: `1.1.0 (2) - Beta Testing Release Candidate`.
   - Masukkan Catatan Rilis (*Release Notes*):
     > *Rilis internal v1.1.0 (build 2) menambahkan integrasi pelaporan crash otomatis via Firebase Crashlytics dan event analitik non-sensitif beta_feedback_sent. Mohon uji alur penyimpanan tugas dan laporkan jika terjadi error.*
4. **Tinjau & Luncurkan:** Periksa peringatan Play Console (target SDK 34/35 terpenuhi, arsitektur 64-bit lengkap). Klik **Start rollout to Internal testing**.
5. **Tautan Opt-in:** Bagikan tautan undangan bergabung pengujian internal hanya kepada email yang terdaftar.

### 4.2 Demonstrasi Alternatif Distribusi Privat & Keterbatasan Layanan
> **Catatan Keterbatasan Layanan:**  
> Pendaftaran akun Google Play Developer Console memerlukan biaya lisensi pengembang resmi sebesar \$25 USD satu kali seumur hidup serta proses verifikasi identitas resmi organisasi/individu (termasuk nomor D-U-N-S atau kartu identitas resmi pemerintah).  
> Sesuai instruksi praktikum: *"Jika akses layanan tidak tersedia, dokumentasikan demonstrasi alternatif dan keterbatasannya. Jangan membuat bukti dashboard atau distribusi yang tidak benar-benar dilakukan."*

**Solusi Alternatif yang Diimplementasikan:**
1. **Firebase App Distribution Track:** Distribusi paket biner rilis melalui Firebase App Distribution CLI / Console untuk tester internal tanpa mempublikasikan ke publik.
2. **Distribusi Privat APK Terverifikasi:** Menggunakan biner `app-release.apk` hasil kompilasi lokal yang dipasang langsung (*sideloading via adb install*) pada perangkat uji untuk melakukan verifikasi fungsional dan telemetri langsung.

---

## 5. Bukti Pengujian Perangkat (Smoke Test & Alur Utama)

Pengujian dilakukan pada perangkat Android uji untuk memverifikasi fungsionalitas utama (*smoke testing*):

| ID Uji | Skenario Pengujian | Langkah Pengujian | Hasil yang Diharapkan | Hasil Aktual | Status |
|:---|:---|:---|:---|:---|:---|
| **TC-01** | Penambahan tugas dengan judul valid | Masukkan `Implementasi Telemetri Crashlytics`, tekan tombol Simpan. | Tugas muncul pada daftar tugas, form dikosongkan. | Tugas berhasil ditambahkan, nomor urut bertambah, form bersih. | **LULUS** |
| **TC-02** | Validasi input kosong / spasi | Masukkan spasi kosong `   `, tekan Simpan. | Ditampilkan error `Judul tugas tidak boleh kosong`, daftar tidak bertambah. | Pesan error validasi merah muncul di bawah field. | **LULUS** |
| **TC-03** | Pemicuan event Analytics non-sensitif | Tekan tombol `Log Analytics (beta_feedback_sent)`. | Muncul SnackBar notifikasi, event tercatat pada audit log telemetri. | SnackBar hijau muncul: *"Event Analytics (beta_feedback_sent) berhasil dikirim!"*. Audit log bertambah. | **LULUS** |
| **TC-04** | Pemicuan Error Non-Fatal Crashlytics | Tekan tombol `Kirim Non-Fatal Error`. | Error non-fatal buatan ditangkap dan dicatat ke Crashlytics tanpa mematikan aplikasi. | SnackBar kuning muncul: *"Error non-fatal uji berhasil dicatat ke Crashlytics!"*. Aplikasi tetap berjalan stabil. | **LULUS** |
| **TC-05** | Dialog Konfirmasi Fatal Crash | Tekan tombol `Uji Crash Fatal`. | Muncul dialog konfirmasi bahaya crash sebelum simulasi dipicu. | Dialog konfirmasi muncul dengan opsi Batal dan Lanjutkan. | **LULUS** |

---

## 6. Konfigurasi Telemetri, Crashlytics & Analytics

### 6.1 Event Analytics Non-Sensitif
Sesuai prinsip **Privacy by Design**:
- Event `beta_feedback_sent`: Mencatat nama layar (`screen_name: home`) dan kategori pengujian (`feedback_category: user_flow_testing`).
- Event `task_created`: Mencatat metrik kuantitatif (`task_count: n`) tanpa mencatat isi teks tugas pengguna guna menjaga kerahasiaan data pribadi (*zero PII transmission*).

### 6.2 Konfigurasi Error Catching Terpusat
```dart
FlutterError.onError = (FlutterErrorDetails details) {
  FlutterError.presentError(details);
  TelemetryService.instance.recordFlutterError(details);
};

PlatformDispatcher.instance.onError = (error, stack) {
  TelemetryService.instance.recordPlatformError(error, stack, fatal: true);
  return true;
};
```

---

## 7. Temuan Bug, Triage, dan Dampak

### Temuan 1: RenderFlex Overflow pada Layar Sempit
- **Deskripsi:** Saat pengujian widget dijalankan pada ukuran layar default pengujian (800x600), komponen `Row` pada judul Panel Telemetri mengalami overflow horizontal sebesar 23 piksel.
- **Tingkat Keparahan:** Low (Visual glitch).
- **Dampak:** Tampilan judul terpotong pada perangkat berlayar sempit (<360dp).
- **Tindakan Perbaikan:**
  1. Membungkus widget `Text` di dalam `Row` menggunakan widget `Expanded`.
  2. Mengganti wrapper luar menjadi `Container` berdekorasi agar tidak bertabrakan dengan selektor `Card` pada pengujian unit daftar tugas.
- **Hasil:** Pengujian ulang 100% lulus tanpa overflow assertion.

---

## 8. Catatan Penggunaan AI & Protokol Sanitasi Log

Dalam proses pengembangan dan analisis potensi masalah rilis, asisten AI dimanfaatkan untuk menganalisis error trace dan strategi signing Android.

### Protokol Sanitasi Log (*Data Redaction Protocol*)
Sebelum log sistem atau error trace diberikan kepada model AI, dilakukan pembersihan data sensitif:
1. **Token & Kunci:** Ganti nilai token JWT/API Key dengan `[REDACTED_BEARER_TOKEN]` atau `[REDACTED_API_KEY]`.
2. **Informasi Pribadi (PII):** Ganti alamat email dengan `user@example.test`, nama dengan `[ANONYMOUS_USER]`.
3. **Jalur Direktori:** Samarkan direktori absolut lokal pengguna (`C:\Users\<username>\...` -> `C:\Users\[USER]\...`).

### Contoh Prompt Sanitasi ke AI
> *"Berikut adalah potongan stack trace saat pengujian layout: `A RenderFlex overflowed by 23 pixels on the right at Row in lib/main.dart:256`. Token, ID pengguna, dan data privat telah dibersihkan. Berikan hipotesis akar penyebab dan rekomendasi perbaikan berbasis kode Flutter."*

### Cara Memverifikasi Saran AI
1. **Kajian Kode Mandiri:** Menelaah apakah kode yang disarankan sesuai dengan standar Flutter lints dan arsitektur aplikasi.
2. **Verifikasi Test Suite:** Menjalankan `flutter test` untuk membuktikan bahwa perbaikan mengatasi masalah tanpa menimbulkan regresi pada alur lain.

---

## 9. Keputusan Rilis (Release Decision) & Langkah Berikutnya

### Evaluasi Metrik Release Gate
- **Tingkat Kelulusan Uji Otomatis:** 100% (29 dari 29 skenario lulus).
- **Static Code Analysis:** Bersih (0 issue pada `flutter analyze --fatal-infos`).
- **Integritas Penandatanganan:** Berkas AAB dan APK terkompilasi dalam mode rilis dengan proteksi keystore terpisah.
- **Stabilitas Telemetri:** Crashlytics dan Analytics terpasang dan diverifikasi mampu menangkap exception non-fatal dan event terencana.

### Keputusan Akhir: **GO (RELEASE APPROVED FOR INTERNAL TESTING)**

### Langkah Selanjutnya:
1. Menyebarkan build `1.1.0+2` kepada 5 orang tester internal melalui jalur distribusi privat/Firebase App Distribution.
2. Memantau dashboard Crashlytics selama 48 jam untuk memastikan metrik *Crash-Free Users* bertahan di atas 99.5%.
3. Menganalisis event `beta_feedback_sent` untuk mengumpulkan catatan evaluasi kegunaan (*usability*) sebelum merencanakan rilis ke *Closed Testing* / *Production Track*.
