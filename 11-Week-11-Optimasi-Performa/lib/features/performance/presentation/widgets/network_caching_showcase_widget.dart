import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/pagination_providers.dart';
import '../../services/dio_client.dart';

/// Tampilan demonstrasi Praktikum 6: Optimasi Jaringan dan Caching
class NetworkCachingShowcaseWidget extends ConsumerWidget {
  const NetworkCachingShowcaseWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cachingPlaygroundProvider);
    final notifier = ref.read(cachingPlaygroundProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildStrategyCard(state, notifier),
        const SizedBox(height: 16),
        _buildActionCard(context, state, notifier),
        const SizedBox(height: 16),
        _buildResultsCard(state),
        const SizedBox(height: 16),
        _buildDioAndCompressionCard(state, notifier),
      ],
    );
  }

  Widget _buildStrategyCard(
    CachingPlaygroundState state,
    CachingPlaygroundNotifier notifier,
  ) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '6. Optimasi Jaringan dan Caching',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Pilih salah satu dari 4 strategi caching utama untuk membandingkan perilaku pengambilan data:',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildChoiceChip(
                  label: 'Stale-While-Revalidate',
                  policy: CachePolicy.staleWhileRevalidate,
                  selected: state.selectedPolicy == CachePolicy.staleWhileRevalidate,
                  onSelected: () => notifier.setPolicy(CachePolicy.staleWhileRevalidate),
                ),
                _buildChoiceChip(
                  label: 'Cache-First',
                  policy: CachePolicy.cacheFirst,
                  selected: state.selectedPolicy == CachePolicy.cacheFirst,
                  onSelected: () => notifier.setPolicy(CachePolicy.cacheFirst),
                ),
                _buildChoiceChip(
                  label: 'Network-First',
                  policy: CachePolicy.networkFirst,
                  selected: state.selectedPolicy == CachePolicy.networkFirst,
                  onSelected: () => notifier.setPolicy(CachePolicy.networkFirst),
                ),
                _buildChoiceChip(
                  label: 'Cache-Only (Offline)',
                  policy: CachePolicy.cacheOnly,
                  selected: state.selectedPolicy == CachePolicy.cacheOnly,
                  onSelected: () => notifier.setPolicy(CachePolicy.cacheOnly),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.indigo.shade100),
              ),
              child: Text(
                _getPolicyDescription(state.selectedPolicy),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.indigo.shade900,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required CachePolicy policy,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: Colors.indigo.shade100,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        color: selected ? Colors.indigo.shade900 : Colors.black87,
      ),
    );
  }

  String _getPolicyDescription(CachePolicy policy) {
    switch (policy) {
      case CachePolicy.staleWhileRevalidate:
        return 'Cocok untuk Data Semi-Realtime (Feed, Daftar Catatan):\n'
            'Tampilkan data cache segera ke UI tanpa loading screen -> fetch data segar di background via Dio -> perbarui UI dan cache lokal.';
      case CachePolicy.cacheFirst:
        return 'Cocok untuk Data Jarang Berubah (Konfigurasi, Master Data):\n'
            'Baca cache lokal terlebih dahulu. Jika kosong, baru fetch dari API dan simpan ke cache.';
      case CachePolicy.networkFirst:
        return 'Cocok untuk Data Kritis Realtime (Chat, Nilai Saham, Saldo/Stok):\n'
            'Utamakan fetch API secara langsung -> simpan respon ke cache -> jika koneksi gagal/error, fallback ke data cache.';
      case CachePolicy.cacheOnly:
        return 'Cocok untuk Mode Offline Penuh:\n'
            'Hanya membaca dari basis data / penyimpanan lokal tanpa pernah memicu request jaringan.';
    }
  }

  Widget _buildActionCard(
    BuildContext context,
    CachingPlaygroundState state,
    CachingPlaygroundNotifier notifier,
  ) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kontrol & Simulasi Jaringan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    const Text('Simulasi Offline:', style: TextStyle(fontSize: 12)),
                    Switch(
                      key: const Key('simulate_offline_switch'),
                      value: state.simulateOffline,
                      onChanged: (_) => notifier.toggleOfflineSimulation(),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  key: const Key('execute_cache_request_btn'),
                  onPressed: state.isLoading ? null : () => notifier.executeRequest(),
                  icon: state.isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 16),
                  label: Text(
                    state.isLoading ? 'Memproses...' : 'Eksekusi Request Jaringan / Cache',
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('clear_logs_btn'),
                  onPressed: notifier.clearLogs,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Bersihkan Log'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsCard(CachingPlaygroundState state) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Sumber Data Terkini:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: state.dataSource.contains('Gagal')
                        ? Colors.red.shade100
                        : (state.dataSource.contains('Fresh')
                            ? Colors.green.shade100
                            : Colors.amber.shade100),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    state.dataSource,
                    key: const Key('data_source_badge'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: state.dataSource.contains('Gagal')
                          ? Colors.red.shade900
                          : (state.dataSource.contains('Fresh')
                              ? Colors.green.shade900
                              : Colors.amber.shade900),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            const Text(
              'Riwayat Log Aktivitas Interceptor & Cache:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              height: 130,
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(8),
              ),
              child: state.logHistory.isEmpty
                  ? const Text(
                      '> Belum ada riwayat log. Tekan tombol eksekusi untuk memulai.',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    )
                  : ListView.builder(
                      itemCount: state.logHistory.length,
                      itemBuilder: (context, i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '> ${state.logHistory[i]}',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              color: Colors.greenAccent,
                            ),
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

  Widget _buildDioAndCompressionCard(
    CachingPlaygroundState state,
    CachingPlaygroundNotifier notifier,
  ) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '3. Dio Interceptor & 4. Kompresi Payload',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              '• Timeout Standar: connectTimeout: 10s, receiveTimeout: 15s\n'
              '• Retry Interceptor: 3 kali percobaan ulang otomatis dengan jeda backoff [1s, 2s, 5s]\n'
              '• Kompresi Server: Header Accept-Encoding: gzip, deflate, br\n'
              '• Payload Kecil: Meminta field spesifik (?fields=id,name,thumb)\n'
              '• Validasi Cache: ETag / If-None-Match (HTTP 304 Not Modified)',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  key: const Key('simulate_retry_interceptor_btn'),
                  onPressed:
                      state.isLoading ? null : notifier.simulateRetryInterceptor,
                  icon: const Icon(Icons.replay_circle_filled, size: 16),
                  label: const Text('Simulasi Retry Interceptor (1s, 2s, 5s)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade50,
                  ),
                ),
                ElevatedButton.icon(
                  key: const Key('simulate_compression_etag_btn'),
                  onPressed:
                      state.isLoading ? null : notifier.simulateCompressionAndETag,
                  icon: const Icon(Icons.compress, size: 16),
                  label: const Text('Uji Kompresi gzip & ETag (304)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade50,
                  ),
                ),
                ElevatedButton.icon(
                  key: const Key('simulate_batch_request_btn'),
                  onPressed:
                      state.isLoading ? null : notifier.simulateBatchRequest,
                  icon: const Icon(Icons.dynamic_feed, size: 16),
                  label: const Text('Uji Batch Request (1x RTT)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade50,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
