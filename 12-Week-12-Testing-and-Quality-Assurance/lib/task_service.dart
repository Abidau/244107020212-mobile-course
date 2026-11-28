import 'dart:async';

/// Kontrak sumber data untuk entitas tugas (Task).
/// Memisahkan sumber data konkret agar kode bisnis dapat diuji secara terisolasi tanpa API sungguhan.
abstract interface class TaskRepository {
  Future<List<String>> getTasks();
}

/// Service bisnis untuk mengelola operasi tugas.
class TaskService {
  TaskService(this._repository);

  final TaskRepository _repository;

  /// Memuat daftar tugas dari repositori secara asinkron.
  Future<List<String>> loadTasks() {
    return _repository.getTasks();
  }
}

/// Implementasi repository in-memory default untuk runtime aplikasi.
class InMemoryTaskRepository implements TaskRepository {
  InMemoryTaskRepository([List<String>? initialTasks])
      : _tasks = initialTasks ?? ['Baca materi', 'Kerjakan praktikum'];

  final List<String> _tasks;

  @override
  Future<List<String>> getTasks() async {
    // Simulasi jeda asinkron ringan
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return List<String>.unmodifiable(_tasks);
  }

  void addTask(String task) {
    _tasks.add(task);
  }
}
