import 'package:flutter/material.dart';
import 'is_valid_task_title.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Testing Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const TaskListPage(),
    );
  }
}

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final TextEditingController _taskController = TextEditingController();
  final List<String> _tasks = [];
  String? _errorMessage;

  void _saveTask() {
    final title = _taskController.text;
    if (isValidTaskTitle(title)) {
      setState(() {
        _tasks.add(title.trim());
        _taskController.clear();
        _errorMessage = null;
      });
    } else {
      setState(() {
        _errorMessage = 'Judul tugas tidak boleh kosong';
      });
    }
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar tugas'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('task-title-field'),
              controller: _taskController,
              decoration: InputDecoration(
                labelText: 'Judul Tugas Baru',
                hintText: 'Masukkan judul tugas...',
                border: const OutlineInputBorder(),
                errorText: _errorMessage,
              ),
              onSubmitted: (_) => _saveTask(),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              key: const Key('save-task-button'),
              onPressed: _saveTask,
              icon: const Icon(Icons.add_task),
              label: const Text('Simpan Tugas'),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const Text(
              'Daftar tugas:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _tasks.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada tugas yang ditambahkan.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _tasks.length,
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text('${index + 1}'),
                            ),
                            title: Text(task),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
