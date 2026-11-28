import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_architecture/features/performance/presentation/pages/optimization_showcase_page.dart';

void main() {
  group('OptimizationShowcasePage Widget Tests', () {
    testWidgets('Renders AppBar and both TabBar options', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: OptimizationShowcasePage(),
          ),
        ),
      );

      expect(find.text('Week 11: Optimasi Performa'), findsOneWidget);
      expect(find.text('1. Profiling DevTools'), findsOneWidget);
      expect(find.text('2. Optimasi Rebuild'), findsOneWidget);
      expect(find.text('3. Pagination & Gambar'), findsOneWidget);
      expect(find.text('4. Jaringan & Cache'), findsOneWidget);
      expect(find.byType(TabBar), findsOneWidget);
    });

    testWidgets('Tab 1: DevTools Profiling View renders guidance and action buttons',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 2000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: OptimizationShowcasePage(),
          ),
        ),
      );

      // Pastikan panduan profiling DevTools ter-render
      expect(find.text('3. Flutter DevTools: Profiling CPU dan Memori'), findsOneWidget);
      expect(find.textContaining('1. Membuka DevTools'), findsOneWidget);
      expect(find.textContaining('flutter run --profile'), findsWidgets);
      expect(find.textContaining('2. Tab Performance (CPU Profiling)'), findsOneWidget);
      expect(find.textContaining('3. Tab Memory (Memory Profiling)'), findsOneWidget);
      expect(find.textContaining('4. Praktik Profiling (6 Langkah SOP)'), findsOneWidget);

      // Cek tombol simulasi interaktif
      expect(find.byKey(const Key('cpu_unoptimized_btn')), findsOneWidget);
      expect(find.byKey(const Key('cpu_optimized_btn')), findsOneWidget);
      expect(find.byKey(const Key('memory_alloc_btn')), findsOneWidget);
      expect(find.byKey(const Key('memory_dispose_btn')), findsOneWidget);

      // Klik alokasi memori
      await tester.tap(find.byKey(const Key('memory_alloc_btn')));
      await tester.pump();
      expect(find.textContaining('Dialokasikan 50000 objek ke Heap Dart'), findsOneWidget);

      // Klik bersihkan buffer memori
      await tester.tap(find.byKey(const Key('memory_dispose_btn')));
      await tester.pump();
      expect(find.textContaining('Buffer dikosongkan (disposed)'), findsOneWidget);
    });

    testWidgets('Tab 2: Switch to Rebuild Optimization tab and interact with 5 techniques',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: OptimizationShowcasePage(),
          ),
        ),
      );

      // Beralih ke Tab 2
      await tester.tap(find.text('2. Optimasi Rebuild'));
      await tester.pumpAndSettle();

      // Pastikan ringkasan 5 penyebab rebuild berlebih muncul
      expect(find.text('4. Mengurangi Widget Rebuild yang Tidak Perlu'), findsOneWidget);
      expect(find.textContaining('1. Lima Penyebab Utama Rebuild Berlebih:'), findsOneWidget);

      // Verifikasi 5 Teknik Ter-render
      expect(find.text('Teknik A: Gunakan const Constructor'), findsOneWidget);
      expect(find.text('Teknik B: Ekstrak Widget ke Class Terpisah'), findsOneWidget);
      expect(find.text('Teknik C: RepaintBoundary untuk Isolasi Paint'), findsOneWidget);
      expect(find.text('Teknik D: Riverpod select & Localized Consumer'), findsOneWidget);
      expect(find.text('Teknik E: Hindari Anonymous Function di Build'), findsOneWidget);

      // Teknik A: Klik tombol Rebuild Parent
      expect(find.text('Parent dipanggil setState: 0 kali'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rebuild_parent_btn')));
      await tester.pump();
      expect(find.text('Parent dipanggil setState: 1 kali'), findsOneWidget);

      // Teknik B: Cek Extracted Items
      expect(find.text('Item A'), findsOneWidget);
      expect(find.text('Item B'), findsOneWidget);
      expect(find.text('Item C'), findsOneWidget);

      // Teknik C: Cek RepaintBoundary Switch
      expect(find.byKey(const Key('active_repaint_boundary')), findsOneWidget);
      await tester.tap(find.byKey(const Key('repaint_boundary_switch')));
      await tester.pump();
      expect(find.byKey(const Key('inactive_repaint_boundary')), findsOneWidget);

      // Teknik D: Riverpod select interaksi
      expect(find.byKey(const Key('selected_counter_text')), findsOneWidget);
      expect(find.byKey(const Key('selected_status_text')), findsOneWidget);
      expect(find.text('Nilai: 0'), findsOneWidget);
      expect(find.text('Siap'), findsOneWidget);

      // Klik tombol increment riverpod counter
      await tester.tap(find.byKey(const Key('increment_riverpod_counter_btn')));
      await tester.pump();
      expect(find.text('Nilai: 1'), findsOneWidget);
      expect(find.text('Siap'), findsOneWidget); // StatusText tetap 'Siap' tanpa rebuild
    });
  });
}
