import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:testing_lab/main.dart' as app;

void main() {
  // Inisialisasi integration test harness
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Pengujian Integrasi End-to-End & Uji Regresi', () {
    testWidgets('pengguna dapat menambahkan tugas', (tester) async {
      // Jalankan fungsi entry point aplikasi sesungguhnya
      app.main();
      await tester.pumpAndSettle();

      // Pastikan aplikasi terbuka dan menampilkan judul halaman
      expect(find.text('Daftar tugas'), findsOneWidget);

      // Masukkan judul tugas baru pada input form
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        'Baca materi',
      );

      // Tekan tombol simpan tugas
      await tester.tap(find.byKey(const Key('save-task-button')));

      // Tunggu hingga rendering dan animasi selesai diperbarui
      await tester.pumpAndSettle();

      // Verifikasi bahwa tugas baru berhasil masuk ke dalam daftar UI
      expect(find.text('Baca materi'), findsOneWidget);
    });

    testWidgets('uji regresi: validasi pencegahan input kosong pada alur penuh aplikasi', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Coba simpan input kosong
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        '   ',
      );
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();

      // Pastikan pesan error tampil dan tugas tidak bertambah secara tidak valid
      expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
    });
  });
}
