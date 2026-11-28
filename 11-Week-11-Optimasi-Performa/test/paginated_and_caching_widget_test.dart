import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_architecture/features/performance/presentation/widgets/network_caching_showcase_widget.dart';
import 'package:week7_clean_architecture/features/performance/presentation/widgets/paginated_list_widget.dart';

void main() {
  group('PaginatedList and NetworkCachingShowcase Widgets Tests', () {
    testWidgets('PaginatedListView renders list items and header info card',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: PaginatedListView(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Header ter-render
      expect(
        find.text('5. Lazy Loading, Pagination, dan Optimasi Gambar'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('paginated_infinite_list')), findsOneWidget);

      // Verifikasi item ter-render
      expect(find.text('Produk Teroptimasi #1'), findsOneWidget);
      expect(find.text('Produk Teroptimasi #2'), findsOneWidget);
    });

    testWidgets('NetworkCachingShowcaseWidget selects policies and executes requests',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: NetworkCachingShowcaseWidget(),
            ),
          ),
        ),
      );

      await tester.pump();

      // Verifikasi komponen ter-render
      expect(find.text('6. Optimasi Jaringan dan Caching'), findsOneWidget);
      expect(find.text('Stale-While-Revalidate'), findsOneWidget);
      expect(find.text('Cache-First'), findsOneWidget);
      expect(find.text('Network-First'), findsOneWidget);
      expect(find.text('Cache-Only (Offline)'), findsOneWidget);

      // Cek tombol dan kontrol
      expect(find.byKey(const Key('execute_cache_request_btn')), findsOneWidget);
      expect(find.byKey(const Key('simulate_offline_switch')), findsOneWidget);

      // Eksekusi request cache/jaringan
      await tester.tap(find.byKey(const Key('execute_cache_request_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byKey(const Key('data_source_badge')), findsOneWidget);

      // Beralih ke Cache-First
      await tester.tap(find.text('Cache-First'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('execute_cache_request_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Test Dio Retry Interceptor Simulator
      expect(find.byKey(const Key('simulate_retry_interceptor_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('simulate_retry_interceptor_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.textContaining('RetryInterceptor'), findsWidgets);

      // Test Kompresi gzip dan ETag Simulator
      expect(find.byKey(const Key('simulate_compression_etag_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('simulate_compression_etag_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('ETag Validated'), findsWidgets);

      // Test Batch Request Simulator
      expect(find.byKey(const Key('simulate_batch_request_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('simulate_batch_request_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Batch Request'), findsWidgets);

      // Bersihkan log
      await tester.tap(find.byKey(const Key('clear_logs_btn')));
      await tester.pump();
    });
  });
}
