import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/is_valid_task_title.dart';

void main() {
  group('isValidTaskTitle - Pengujian Berdasarkan Perilaku', () {
    test('menerima judul yang berisi teks', () {
      expect(isValidTaskTitle('Belajar Flutter'), isTrue);
    });

    test('menolak teks kosong atau hanya spasi', () {
      expect(isValidTaskTitle(''), isFalse);
      expect(isValidTaskTitle('   '), isFalse);
    });
  });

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

  group('isValidTaskTitle - Pengujian Kasus Tepi (Edge Cases)', () {
    test('menolak masukan dengan whitespace tab dan newline saja', () {
      // Arrange & Act & Assert
      expect(isValidTaskTitle('\t\t'), isFalse);
      expect(isValidTaskTitle('\n\r\n'), isFalse);
      expect(isValidTaskTitle(' \t \n '), isFalse);
    });

    test('menerima teks yang diapit oleh spasi di awal dan akhir', () {
      // Arrange: spasi di awal dan akhir akan diabaikan oleh trim()
      const titleWithPadding = '   Membaca Dokumentasi Flutter   ';

      // Act
      final result = isValidTaskTitle(titleWithPadding);

      // Assert
      expect(result, isTrue);
    });

    test('menerima batas bawah masukan satu karakter tunggal', () {
      // Arrange
      const singleChar = 'A';

      // Act & Assert
      expect(isValidTaskTitle(singleChar), isTrue);
    });

    test('menerima masukan teks panjang (nilai batas atas)', () {
      // Arrange: teks sepanjang 200 karakter
      final longTitle = 'Refactoring dan otomatisasi unit test ' * 6;

      // Act & Assert
      expect(isValidTaskTitle(longTitle), isTrue);
    });

    test('menerima masukan karakter simbol, angka, dan emoji', () {
      // Arrange & Act & Assert
      expect(isValidTaskTitle('12345'), isTrue);
      expect(isValidTaskTitle('#FlutterQA_2026!'), isTrue);
      expect(isValidTaskTitle('🚀 Deploy ke Production'), isTrue);
    });
  });
}
