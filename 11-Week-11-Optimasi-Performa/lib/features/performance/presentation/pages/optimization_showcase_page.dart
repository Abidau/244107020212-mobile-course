import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/performance_providers.dart';
import '../widgets/network_caching_showcase_widget.dart';
import '../widgets/paginated_list_widget.dart';
import '../widgets/rebuild_tracker_widget.dart';

/// Halaman Showcase Praktikum Minggu 11: Optimasi Performa
/// Memuat empat fokus praktikum:
/// 1. Flutter DevTools: Profiling CPU dan Memori
/// 2. Mengurangi Widget Rebuild yang Tidak Perlu (5 Teknik Optimasi)
/// 3. Lazy Loading, Pagination, dan Optimasi Gambar
/// 4. Optimasi Jaringan, Caching, dan Dio Interceptor
class OptimizationShowcasePage extends StatefulWidget {
  const OptimizationShowcasePage({super.key});

  @override
  State<OptimizationShowcasePage> createState() =>
      _OptimizationShowcasePageState();
}

class _OptimizationShowcasePageState extends State<OptimizationShowcasePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Week 11: Optimasi Performa'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(
              icon: Icon(Icons.analytics_outlined),
              text: '1. Profiling DevTools',
            ),
            Tab(
              icon: Icon(Icons.flash_on_outlined),
              text: '2. Optimasi Rebuild',
            ),
            Tab(
              icon: Icon(Icons.photo_library_outlined),
              text: '3. Pagination & Gambar',
            ),
            Tab(
              icon: Icon(Icons.cloud_sync_outlined),
              text: '4. Jaringan & Cache',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          DevToolsProfilingView(),
          WidgetRebuildOptimizationView(),
          PaginatedListView(),
          NetworkCachingShowcaseWidget(),
        ],
      ),
    );
  }
}

// ============================================================================
// BAGIAN 1: FLUTTER DEVTOOLS: PROFILING CPU DAN MEMORI
// ============================================================================

class DevToolsProfilingView extends StatefulWidget {
  const DevToolsProfilingView({super.key});

  @override
  State<DevToolsProfilingView> createState() => _DevToolsProfilingViewState();
}

class _DevToolsProfilingViewState extends State<DevToolsProfilingView> {
  bool _isSimulatingCpu = false;
  String _cpuSimulationResult = 'Belum dijalankan';
  double _elapsedMs = 0.0;

  bool _isSimulatingMemory = false;
  String _memorySimulationResult = 'Belum dijalankan';
  List<String> _allocatedMemoryBuffer = [];

  // Demonstrasi CPU Heavy: sengaja di UI Thread vs di Isolate
  Future<void> _runHeavyCpuUnoptimized() async {
    setState(() {
      _isSimulatingCpu = true;
      _cpuSimulationResult = 'Menjalankan operasi berat di UI Thread...';
    });

    final stopwatch = Stopwatch()..start();
    // Operasi berat sinkron di UI thread yang menyebabkan frame drop (Jank > 32ms)
    var sum = 0;
    for (var i = 0; i < 20000000; i++) {
      sum += (i % 7);
    }
    stopwatch.stop();

    if (!mounted) return;
    setState(() {
      _isSimulatingCpu = false;
      _elapsedMs = stopwatch.elapsedMilliseconds.toDouble();
      _cpuSimulationResult =
          'Selesai di UI Thread: ${_elapsedMs.toStringAsFixed(1)} ms (Potensi Jank Frame Merah > 32 ms! Hasil: $sum)';
    });
  }

  // Operasi berat teroptimasi menggunakan compute (background isolate)
  Future<void> _runHeavyCpuOptimized() async {
    setState(() {
      _isSimulatingCpu = true;
      _cpuSimulationResult = 'Menjalankan operasi di Background Isolate (compute)...';
    });

    final stopwatch = Stopwatch()..start();
    final sum = await compute(_heavyCalculationTask, 20000000);
    stopwatch.stop();

    if (!mounted) return;
    setState(() {
      _isSimulatingCpu = false;
      _elapsedMs = stopwatch.elapsedMilliseconds.toDouble();
      _cpuSimulationResult =
          'Selesai di Background Isolate: ${_elapsedMs.toStringAsFixed(1)} ms (UI Thread tetap 60 FPS Hijau! Hasil: $sum)';
    });
  }

  // Simulasi memory allocation dan clean garbage collection / disposal
  void _runMemoryAllocationSimulation() {
    setState(() {
      _isSimulatingMemory = true;
      // Alokasikan list string besar untuk mensimulasikan peningkatan heap
      _allocatedMemoryBuffer = List.generate(50000, (i) => 'DataBuffer_Item_$i');
      _memorySimulationResult =
          'Dialokasikan ${_allocatedMemoryBuffer.length} objek ke Heap Dart. (Simulasi Heap Snapshot)';
    });
  }

  void _runMemoryDisposeClean() {
    setState(() {
      _allocatedMemoryBuffer.clear();
      _isSimulatingMemory = false;
      _memorySimulationResult =
          'Buffer dikosongkan (disposed). Objek siap dikoleksi oleh Garbage Collector (GC Event).';
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildGuideCard(
          title: '3. Flutter DevTools: Profiling CPU dan Memori',
          subtitle: 'Panduan Praktik & Arsitektur Profiling Aplikasi Mobile',
          color: Colors.indigo.shade50,
          borderColor: Colors.indigo.shade300,
          children: const [
            Text(
              '1. Membuka DevTools',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            SizedBox(height: 6),
            Text(
              'Jalankan aplikasi dari terminal menggunakan mode --profile:\n'
              '• flutter run --profile\n'
              '• Atau: flutter run -d <device> --profile\n'
              '• Buka DevTools di browser: http://127.0.0.1:9100\n\n'
              'Catatan Penting:\n'
              'Gunakan mode --profile (bukan --debug atau --release) untuk profiling yang akurat. '
              'Mode debug memiliki overhead assertion & check yang signifikan, sedangkan mode release menonaktifkan service extensions.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            Divider(height: 24),
            Text(
              '2. Tab Performance (CPU Profiling)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            SizedBox(height: 6),
            Text(
              '• Flame Chart: Visualisasi call stack per frame — cari frame merah (jank)\n'
              '• Timeline Events: Event build, layout, paint, GC, HTTP\n'
              '• Frame Chart: Bar per frame — hijau (<16 ms), kuning (16–32 ms), merah (>32 ms)\n'
              '• Track UI Thread: cari build, layout, paint yang lama\n'
              '• Track Raster Thread: cari rasterize, image decode yang lama',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            Divider(height: 24),
            Text(
              '3. Tab Memory (Memory Profiling)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            SizedBox(height: 6),
            Text(
              '• Heap Size: Total memori yang dialokasikan pada aplikasi\n'
              '• Used/External: Memori objek Dart runtime + native (gambar, texture)\n'
              '• GC Events: Garbage collection — frekuensi GC yang tinggi menandakan tekanan memori\n'
              '• Heap Snapshot: Ambil snapshot → filter class → cari instance yang tidak dibutuhkan\n'
              '• Leak Detection: Bandingkan snapshot sebelum/sesudah navigasi layar',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            Divider(height: 24),
            Text(
              '4. Praktik Profiling (6 Langkah SOP)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            SizedBox(height: 6),
            Text(
              '1. Jalankan aplikasi dengan: flutter run --profile\n'
              '2. Buka DevTools → tab Performance\n'
              '3. Klik Record → gunakan aplikasi secara normal (scroll, navigasi, load data)\n'
              '4. Klik Stop → analisis frame merah/kuning\n'
              '5. Klik frame bermasalah → lihat Flame Chart → identifikasi fungsi paling atas yang lama\n'
              '6. Perbaiki kode → ulangi profiling untuk verifikasi perbaikan',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildActionCard(
          title: 'Simulasi Interaktif: CPU Profiling (UI vs Isolate)',
          subtitle:
              'Bandingkan dampak beban CPU pada UI thread (Jank) versus Background Isolate (Smooth 60 FPS).',
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  key: const Key('cpu_unoptimized_btn'),
                  onPressed: _isSimulatingCpu ? null : _runHeavyCpuUnoptimized,
                  icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  label: const Text('CPU Berat di UI Thread (Jank)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade50,
                  ),
                ),
                ElevatedButton.icon(
                  key: const Key('cpu_optimized_btn'),
                  onPressed: _isSimulatingCpu ? null : _runHeavyCpuOptimized,
                  icon: const Icon(Icons.bolt, color: Colors.green),
                  label: const Text('CPU di Isolate (compute)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade50,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Icon(
                    _isSimulatingCpu
                        ? Icons.hourglass_top
                        : (_elapsedMs > 32
                            ? Icons.error_outline
                            : Icons.check_circle_outline),
                    color: _elapsedMs > 32 ? Colors.red : Colors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _cpuSimulationResult,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildActionCard(
          title: 'Simulasi Interaktif: Memory Heap & Disposal',
          subtitle:
              'Simulasi alokasi buffer memori pada Dart Heap dan pelepasan memori untuk menghindari Memory Leak.',
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  key: const Key('memory_alloc_btn'),
                  onPressed: _isSimulatingMemory ? null : _runMemoryAllocationSimulation,
                  icon: const Icon(Icons.add_chart, color: Colors.indigo),
                  label: const Text('Alokasikan 50.000 Objek (Heap)'),
                ),
                ElevatedButton.icon(
                  key: const Key('memory_dispose_btn'),
                  onPressed: !_isSimulatingMemory ? null : _runMemoryDisposeClean,
                  icon: const Icon(Icons.cleaning_services, color: Colors.teal),
                  label: const Text('Bersihkan Buffer (GC Clean)'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                _memorySimulationResult,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGuideCard({
    required String title,
    required String subtitle,
    required Color color,
    required Color borderColor,
    required List<Widget> children,
  }) {
    return Card(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor),
      ),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.indigo.shade900,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

// Fungsi top-level untuk isolate compute
int _heavyCalculationTask(int count) {
  var sum = 0;
  for (var i = 0; i < count; i++) {
    sum += (i % 7);
  }
  return sum;
}

// ============================================================================
// BAGIAN 2: MENGURANGI WIDGET REBUILD YANG TIDAK PERLU (5 TEKNIK OPTIMASI)
// ============================================================================

class WidgetRebuildOptimizationView extends ConsumerStatefulWidget {
  const WidgetRebuildOptimizationView({super.key});

  @override
  ConsumerState<WidgetRebuildOptimizationView> createState() =>
      _WidgetRebuildOptimizationViewState();
}

class _WidgetRebuildOptimizationViewState
    extends ConsumerState<WidgetRebuildOptimizationView> {
  int _parentStateCounter = 0;
  int _nonConstChildBuildCount = 0;
  bool _isRepaintBoundaryActive = true;

  // Tear-off callback method (Teknik E)
  void _onIncrementParent() {
    setState(() {
      _parentStateCounter++;
    });
  }

  void _onResetCounters() {
    setState(() {
      _parentStateCounter = 0;
      _nonConstChildBuildCount = 0;
    });
    ref.read(optimizationMetricsProvider.notifier).reset();
  }

  void _toggleRepaintBoundary() {
    setState(() {
      _isRepaintBoundaryActive = !_isRepaintBoundaryActive;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Ringkasan Penyebab Rebuild Berlebih
        Card(
          color: Colors.amber.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.amber.shade300),
          ),
          elevation: 0,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '4. Mengurangi Widget Rebuild yang Tidak Perlu',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  '1. Lima Penyebab Utama Rebuild Berlebih:',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                SizedBox(height: 4),
                Text(
                  '• setState pada widget root yang besar\n'
                  '• Provider/Riverpod listener pada widget yang tidak memerlukannya\n'
                  '• ListView.builder tanpa const item\n'
                  '• Anonymous function di build method (closure baru tiap frame)\n'
                  '• StatefulWidget yang seharusnya StatelessWidget',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Kontrol Rebuild Parent
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Simulasi Parent Rebuild',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Parent dipanggil setState: $_parentStateCounter kali',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      key: const Key('rebuild_parent_btn'),
                      // Menggunakan Tear-Off (Teknik E)
                      onPressed: _onIncrementParent,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Rebuild Parent'),
                    ),
                    OutlinedButton(
                      key: const Key('reset_rebuild_btn'),
                      // Menggunakan Tear-Off (Teknik E)
                      onPressed: _onResetCounters,
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // TEKNIK A: Gunakan const Constructor
        _buildSectionCard(
          title: 'Teknik A: Gunakan const Constructor',
          description:
              'Widget bertipe const didaftarkan sebagai instans kanonikal tunggal di memori. '
              'Saat parent melakukan setState/rebuild, widget const TIDAK akan di-rebuild ulang.',
          child: Row(
            children: [
              Expanded(
                child: _NonConstRebuildTrackerBox(
                  parentCounter: _parentStateCounter,
                  onRebuild: () {
                    _nonConstChildBuildCount++;
                  },
                  buildCount: _nonConstChildBuildCount + 1,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: _ConstRebuildTrackerBox(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // TEKNIK B: Ekstrak Widget ke Class Terpisah
        _buildSectionCard(
          title: 'Teknik B: Ekstrak Widget ke Class Terpisah',
          description:
              'Daripada mendefinisikan UI besar di dalam satu method build, ekstrak widget ke StatelessWidget terpisah. '
              'Dengan class terpisah, widget dapat diberi const dan hanya me-rebuild dirinya sendiri ketika parameternya berubah.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daftar Item Terisolasi (Extracted Widgets):',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: const [
                  Expanded(
                    child: ExtractedItemCard(
                      title: 'Item A',
                      subtitle: 'Stateless const item',
                      color: Colors.blue,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ExtractedItemCard(
                      title: 'Item B',
                      subtitle: 'Stateless const item',
                      color: Colors.purple,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ExtractedItemCard(
                      title: 'Item C',
                      subtitle: 'Stateless const item',
                      color: Colors.teal,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // TEKNIK C: Gunakan RepaintBoundary untuk Isolasi Paint
        _buildSectionCard(
          title: 'Teknik C: RepaintBoundary untuk Isolasi Paint',
          description:
              'RepaintBoundary mengisolasi fase paint widget mahal ke render layer terpisah. '
              'Perubahan tampilan pada child tidak memicu repainting widget parent atau widget di sekitarnya.',
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isRepaintBoundaryActive
                        ? 'Status: RepaintBoundary Aktif'
                        : 'Status: RepaintBoundary Non-aktif',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _isRepaintBoundaryActive
                          ? Colors.green.shade800
                          : Colors.red.shade800,
                    ),
                  ),
                  Switch(
                    key: const Key('repaint_boundary_switch'),
                    value: _isRepaintBoundaryActive,
                    onChanged: (val) => _toggleRepaintBoundary(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_isRepaintBoundaryActive)
                const RepaintBoundary(
                  key: Key('active_repaint_boundary'),
                  child: PulsingExpensiveWidget(),
                )
              else
                const PulsingExpensiveWidget(key: Key('inactive_repaint_boundary')),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // TEKNIK D: Riverpod: select dan Consumer Terlokalisir
        _buildSectionCard(
          title: 'Teknik D: Riverpod select & Localized Consumer',
          description:
              'Menggunakan ref.watch(provider.select((s) => s.counter)) hanya me-rebuild widget saat field terpilih berubah. '
              'Perubahan pada field statusText TIDAK memicu rebuild pada widget yang hanya mendengarkan counter!',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    key: const Key('increment_riverpod_counter_btn'),
                    onPressed: () {
                      ref
                          .read(optimizationMetricsProvider.notifier)
                          .incrementCounter();
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Increment Counter (+1)'),
                  ),
                  ElevatedButton.icon(
                    key: const Key('update_riverpod_status_btn'),
                    onPressed: () {
                      final now = DateTime.now();
                      ref
                          .read(optimizationMetricsProvider.notifier)
                          .updateStatus('Status Diperbarui: ${now.second}s');
                    },
                    icon: const Icon(Icons.edit_note, size: 16),
                    label: const Text('Ubah StatusText Saja'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: const [
                  Expanded(child: SelectedCounterConsumerWidget()),
                  SizedBox(width: 8),
                  Expanded(child: SelectedStatusConsumerWidget()),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // TEKNIK E: Hindari Anonymous Function di Build
        _buildSectionCard(
          title: 'Teknik E: Hindari Anonymous Function di Build',
          description:
              'Penulisan anonymous function (onPressed: () => doSomething()) mengalokasikan closure baru pada heap setiap frame build. '
              'Gunakan method reference / tear-off (onPressed: doSomething) atau handler yang sudah didefinisikan (onPressed: _handlePress).',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.close, color: Colors.red, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '// Buruk: Closure baru dialokasikan tiap frame\nonPressed: () => _handleSubmit()',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check, color: Colors.green, size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '// Baik: Tear-off atau method reference\nonPressed: _handleSubmit',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String description,
    required Widget child,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.3),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
// HELPER WIDGETS UNTUK TEKNIK OPTIMASI
// ----------------------------------------------------------------------------

/// Widget Non-const untuk membuktikan ia ter-rebuild setiap parent rebuild
class _NonConstRebuildTrackerBox extends StatelessWidget {
  _NonConstRebuildTrackerBox({
    required this.parentCounter,
    required this.onRebuild,
    required this.buildCount,
  }) {
    onRebuild();
  }

  final int parentCounter;
  final VoidCallback onRebuild;
  final int buildCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tanpa const',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'Rebuild: $buildCount kali',
            style: const TextStyle(fontSize: 12, color: Colors.amber),
          ),
          const SizedBox(height: 6),
          const RebuildCounterBadge(
            count: 0,
            label: 'Non-const Child',
            isOptimized: false,
          ),
        ],
      ),
    );
  }
}

/// Widget const untuk membuktikan ia TIDAK di-rebuild ulang saat parent rebuild
class _ConstRebuildTrackerBox extends StatelessWidget {
  const _ConstRebuildTrackerBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dengan const',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          SizedBox(height: 4),
          Text(
            'Rebuild: 1 kali (tetap)',
            style: TextStyle(fontSize: 12, color: Colors.green),
          ),
          SizedBox(height: 6),
          RebuildCounterBadge(
            count: 1,
            label: 'Const Widget',
            isOptimized: true,
          ),
        ],
      ),
    );
  }
}

/// Widget terisolasi (Teknik B)
class ExtractedItemCard extends StatelessWidget {
  const ExtractedItemCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final String title;
  final String subtitle;
  final MaterialColor color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: color.shade900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 10, color: color.shade700),
          ),
        ],
      ),
    );
  }
}

/// Widget simulasi animasi mahal untuk isolasi RepaintBoundary (Teknik C)
class PulsingExpensiveWidget extends StatelessWidget {
  const PulsingExpensiveWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo.shade500, Colors.deepPurple.shade600],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.palette_outlined, color: Colors.white),
          SizedBox(width: 8),
          Text(
            'Render Layer Terisolasi (RepaintBoundary)',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget mendengarkan field counter via .select() (Teknik D)
class SelectedCounterConsumerWidget extends ConsumerWidget {
  const SelectedCounterConsumerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counter = ref.watch(
      optimizationMetricsProvider.select((state) => state.counter),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Listener Counter (select):',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            'Nilai: $counter',
            key: const Key('selected_counter_text'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hanya rebuild jika counter berubah',
            style: TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

/// Widget mendengarkan field statusText via .select() (Teknik D)
class SelectedStatusConsumerWidget extends ConsumerWidget {
  const SelectedStatusConsumerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusText = ref.watch(
      optimizationMetricsProvider.select((state) => state.statusText),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.teal.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Listener Status (select):',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            statusText,
            key: const Key('selected_status_text'),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'TIDAK rebuild saat counter naik!',
            style: TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
