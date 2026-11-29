import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/task_service.dart';

/// Implementasi FakeTaskRepository untuk mensimulasikan sumber data
/// tanpa bergantung pada koneksi jaringan sungguhan atau server eksternal.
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

void main() {
  group('TaskService - Pengujian Kode Asinkron & Dependensi', () {
    test('meneruskan data dari repository', () async {
      // Arrange: Siapkan fake repository berisi data tugas awal
      final fakeRepository = FakeTaskRepository(tasks: ['Baca materi']);
      final service = TaskService(fakeRepository);

      // Act: Panggil method asinkron loadTasks()
      final result = await service.loadTasks();

      // Assert: Pastikan data yang dikembalikan sama persis dengan fake repository
      expect(result, ['Baca materi']);
    });

    test('memastikan exception dilempar saat repository mengalami kegagalan (tidak diam-diam menjadi list kosong)', () async {
      // Arrange: Siapkan fake repository dengan error
      final expectedException = Exception('Koneksi jaringan terputus (503)');
      final fakeRepository = FakeTaskRepository(error: expectedException);
      final service = TaskService(fakeRepository);

      // Act & Assert: Pengujian memastikan exception diteruskan dan tidak disembunyikan
      expect(() async => await service.loadTasks(), throwsA(isA<Exception>()));
    });

    test('mengembalikan daftar kosong ketika repository memang tidak memiliki data tugas', () async {
      // Arrange
      final fakeRepository = FakeTaskRepository(tasks: const []);
      final service = TaskService(fakeRepository);

      // Act
      final result = await service.loadTasks();

      // Assert: Hasil harus berupa list kosong yang valid
      expect(result, isEmpty);
      expect(result.length, 0);
    });

    test(
      'meneruskan banyak item tugas dengan urutan dan konten yang konsisten',
      () async {
        // Arrange
        const initialTasks = [
          'Baca materi testing',
          'Buat unit test',
          'Jalankan widget test',
          'Eksekusi integration test',
        ];
        final fakeRepository = FakeTaskRepository(tasks: initialTasks);
        final service = TaskService(fakeRepository);

        // Act
        final result = await service.loadTasks();

        // Assert
        expect(result, equals(initialTasks));
        expect(result.first, 'Baca materi testing');
        expect(result.last, 'Eksekusi integration test');
      },
    );
  });

  group('InMemoryTaskRepository - Pengujian Implementasi Runtime Konkret', () {
    test('mengembalikan tugas awal bawaan secara asinkron', () async {
      final repository = InMemoryTaskRepository();
      final tasks = await repository.getTasks();
      expect(tasks, contains('Baca materi'));
      expect(tasks, contains('Kerjakan praktikum'));
    });

    test('dapat menambahkan tugas baru ke penyimpanan memori', () async {
      final repository = InMemoryTaskRepository(['Tugas awal']);
      repository.addTask('Tugas tambahan');
      final tasks = await repository.getTasks();
      expect(tasks, ['Tugas awal', 'Tugas tambahan']);
    });
  });
}
