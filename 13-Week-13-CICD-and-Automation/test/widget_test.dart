import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/main.dart';

void main() {
  group('Pengujian Widget - Tampilan & Interaksi Pengguna', () {
    // 1. Bangun widget dan periksa hasilnya (sesuai modul praktikum)
    testWidgets('menampilkan judul halaman tugas', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('Daftar tugas'))),
      );

      expect(find.text('Daftar tugas'), findsOneWidget);
    });

    testWidgets('menampilkan judul halaman tugas pada aplikasi lengkap', (
      WidgetTester tester,
    ) async {
      // Arrange & Act
      await tester.pumpWidget(const MyApp());

      // Assert
      expect(find.text('Daftar tugas'), findsOneWidget);
      expect(find.text('Belum ada tugas yang ditambahkan.'), findsOneWidget);
    });

    // 2. Uji interaksi pengguna (sesuai modul praktikum)
    testWidgets('pengguna dapat memasukkan judul tugas dan menyimpannya', (
      WidgetTester tester,
    ) async {
      // Arrange: Render aplikasi utama
      await tester.pumpWidget(const MyApp());

      // Act: Masukkan teks pada TextField dengan Key 'task-title-field'
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        'Baca materi',
      );

      // Tekan tombol simpan dengan Key 'save-task-button'
      await tester.tap(find.byKey(const Key('save-task-button')));

      // Panggil pumpAndSettle untuk memastikan seluruh frame dan animasi selesai dirender
      await tester.pumpAndSettle();

      // Assert: Pastikan tugas 'Baca materi' berhasil muncul pada daftar
      expect(find.text('Baca materi'), findsOneWidget);
      // Pastikan pesan data kosong sudah tidak ditampilkan lagi
      expect(find.text('Belum ada tugas yang ditambahkan.'), findsNothing);
    });

    // 3. Uji kasus tepi: Input tidak valid / kosong & pesan error
    testWidgets('menolak input kosong atau spasi dan menampilkan pesan error', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(const MyApp());

      // Act: Masukkan spasi kosong lalu simpan
      await tester.enterText(find.byKey(const Key('task-title-field')), '    ');
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();

      // Assert: Harus memunculkan pesan error validasi
      expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);
      // Pastikan tidak ada kartu tugas baru yang dibuat
      expect(find.byType(Card), findsNothing);
    });

    // 4. Uji interaksi berulang (multiple tasks)
    testWidgets('dapat menambahkan beberapa tugas secara berurutan', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(const MyApp());

      // Tugas 1
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        'Tugas 1: Unit Test',
      );
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();

      // Tugas 2
      await tester.enterText(
        find.byKey(const Key('task-title-field')),
        'Tugas 2: Widget Test',
      );
      await tester.tap(find.byKey(const Key('save-task-button')));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Tugas 1: Unit Test'), findsOneWidget);
      expect(find.text('Tugas 2: Widget Test'), findsOneWidget);
      expect(find.byType(Card), findsNWidgets(2));
    });

    // 5. Uji submit form via keyboard action (onSubmitted)
    testWidgets(
      'pengguna dapat menyimpan tugas melalui aksi submit keyboard (onSubmitted)',
      (WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(const MyApp());

        // Act
        await tester.enterText(
          find.byKey(const Key('task-title-field')),
          'Tugas via Enter',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Assert
        expect(find.text('Tugas via Enter'), findsOneWidget);
      },
    );
  });
}
