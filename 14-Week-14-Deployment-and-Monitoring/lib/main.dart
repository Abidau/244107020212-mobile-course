import 'dart:ui';

import 'package:flutter/material.dart';

import 'is_valid_task_title.dart';
import 'telemetry_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase & Layanan Telemetri
  await TelemetryService.instance.initialize();

  // Konfigurasi penanganan error fatal Flutter ke Crashlytics
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    TelemetryService.instance.recordFlutterError(details);
  };

  // Konfigurasi penanganan asynchronous unhandled platform error
  PlatformDispatcher.instance.onError = (error, stack) {
    TelemetryService.instance.recordPlatformError(error, stack, fatal: true);
    return true;
  };

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Testing Lab - Release Candidate 1.1.0+2',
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

      // Catat event non-sensitif ke telemetry (Analytics)
      TelemetryService.instance.logTaskAdded(currentTaskCount: _tasks.length);
    } else {
      setState(() {
        _errorMessage = 'Judul tugas tidak boleh kosong';
      });
    }
  }

  void _handleSendBetaFeedback() async {
    await TelemetryService.instance.logBetaFeedbackSent(
      screenName: 'home',
      feedbackCategory: 'user_flow_testing',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Event Analytics (beta_feedback_sent) berhasil dikirim!'),
        backgroundColor: Colors.teal,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleTriggerNonFatalError() async {
    await TelemetryService.instance.recordNonFatalTestError(
      message:
          'Uji manual error non-fatal pada pengujian internal release v1.1.0+2',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Error non-fatal uji berhasil dicatat ke Crashlytics!'),
        backgroundColor: Colors.amber,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleTriggerFatalCrash() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Uji Crash Fatal'),
        content: const Text(
          'Tindakan ini akan memicu simulasi crash fatal untuk verifikasi Crashlytics. Lakukan hanya di perangkat uji!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              TelemetryService.instance.triggerFatalCrashTest();
            },
            child: const Text(
              'Lanjutkan Crash',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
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
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Info Rilis v1.1.0+2',
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: 'Testing Lab Beta',
                applicationVersion: '1.1.0+2',
                applicationLegalese:
                    'Praktikum Minggu 14 - Deployment & Monitoring',
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Banner Info Kandidat Rilis
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.deepPurple.shade200),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified, color: Colors.deepPurple, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kandidat Rilis: v1.1.0 (Build 2) • Track: Internal Testing',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.deepPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Form Tambah Tugas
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
              const SizedBox(height: 16),

              // Bagian Daftar Tugas
              const Divider(),
              const Text(
                'Daftar tugas:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _tasks.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Center(
                        child: Text(
                          'Belum ada tugas yang ditambahkan.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _tasks.length,
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            leading: CircleAvatar(child: Text('${index + 1}')),
                            title: Text(task),
                          ),
                        );
                      },
                    ),
              const SizedBox(height: 20),

              // Panel Kontrol Telemetri & QA Monitoring
              Container(
                decoration: BoxDecoration(
                  color: Colors.blueGrey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blueGrey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.monitor_heart, color: Colors.blueGrey),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Panel Pengujian Telemetri (Analytics & Crashlytics)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Picu event non-sensitif dan crash buatan untuk memverifikasi dashboard monitoring sesuai panduan praktikum:',
                        style: TextStyle(fontSize: 12, color: Colors.black87),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            key: const Key('log-feedback-button'),
                            onPressed: _handleSendBetaFeedback,
                            icon: const Icon(
                              Icons.analytics_outlined,
                              size: 16,
                            ),
                            label: const Text(
                              'Log Analytics (beta_feedback_sent)',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal.shade700,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          ElevatedButton.icon(
                            key: const Key('trigger-nonfatal-button'),
                            onPressed: _handleTriggerNonFatalError,
                            icon: const Icon(Icons.bug_report, size: 16),
                            label: const Text('Kirim Non-Fatal Error'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber.shade800,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          ElevatedButton.icon(
                            key: const Key('trigger-crash-button'),
                            onPressed: _handleTriggerFatalCrash,
                            icon: const Icon(Icons.warning, size: 16),
                            label: const Text('Uji Crash Fatal'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade700,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Log Audit Telemetri Lokal (Realtime):',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                TelemetryService.instance.clearLogs(),
                            child: const Text(
                              'Bersihkan Log',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        height: 120,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: ValueListenableBuilder<List<String>>(
                          valueListenable:
                              TelemetryService.instance.logsNotifier,
                          builder: (context, logs, _) {
                            if (logs.isEmpty) {
                              return const Center(
                                child: Text(
                                  'Belum ada log telemetri yang terpicu.',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                              );
                            }
                            return ListView.builder(
                              itemCount: logs.length,
                              itemBuilder: (ctx, i) => Text(
                                logs[i],
                                style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
