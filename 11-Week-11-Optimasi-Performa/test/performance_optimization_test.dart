import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week7_clean_architecture/features/performance/presentation/providers/performance_providers.dart';

void main() {
  group('Performance Providers Unit Tests', () {
    test('Initial state of OptimizationMetricsNotifier is default values', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(optimizationMetricsProvider);
      expect(state.counter, 0);
      expect(state.statusText, 'Siap');
      expect(state.themeMode, 'Sistem');
      expect(state.filterCategory, 'Semua');
    });

    test('incrementCounter increments counter without mutating statusText', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(optimizationMetricsProvider.notifier);
      notifier.incrementCounter();

      final state = container.read(optimizationMetricsProvider);
      expect(state.counter, 1);
      expect(state.statusText, 'Siap');

      notifier.incrementCounter();
      expect(container.read(optimizationMetricsProvider).counter, 2);
    });

    test('updateStatus updates statusText without mutating counter', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(optimizationMetricsProvider.notifier);
      notifier.incrementCounter();
      notifier.updateStatus('Sedang Memuat');

      final state = container.read(optimizationMetricsProvider);
      expect(state.counter, 1);
      expect(state.statusText, 'Sedang Memuat');
    });

    test('reset clears metrics back to default values', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(optimizationMetricsProvider.notifier);
      notifier.incrementCounter();
      notifier.updateStatus('Proses');
      notifier.updateCategory('Finansial');

      notifier.reset();

      final state = container.read(optimizationMetricsProvider);
      expect(state.counter, 0);
      expect(state.statusText, 'Siap');
      expect(state.filterCategory, 'Semua');
    });

    test('Riverpod select only triggers listener when selected field changes', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      var counterListenerCallCount = 0;
      var statusListenerCallCount = 0;

      // Listen specifically to counter field
      container.listen<int>(
        optimizationMetricsProvider.select((s) => s.counter),
        (previous, next) {
          counterListenerCallCount++;
        },
      );

      // Listen specifically to status field
      container.listen<String>(
        optimizationMetricsProvider.select((s) => s.statusText),
        (previous, next) {
          statusListenerCallCount++;
        },
      );

      // 1. Ubah counter
      container.read(optimizationMetricsProvider.notifier).incrementCounter();
      // Counter listener dipanggil, tapi status listener TIDAK dipanggil!
      expect(counterListenerCallCount, 1);
      expect(statusListenerCallCount, 0);

      // 2. Ubah statusText
      container.read(optimizationMetricsProvider.notifier).updateStatus('Aktif');
      // Status listener dipanggil, tapi counter listener TIDAK bertambah!
      expect(counterListenerCallCount, 1);
      expect(statusListenerCallCount, 1);
    });

    test('RebuildTrackerNotifier tracks and resets counts properly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(rebuildTrackerProvider.notifier);
      expect(container.read(rebuildTrackerProvider).parentRebuildCount, 0);

      notifier.recordParentRebuild();
      notifier.recordUnoptimizedRebuild();
      notifier.recordOptimizedRebuild();
      notifier.recordSelectWatchedRebuild();

      var state = container.read(rebuildTrackerProvider);
      expect(state.parentRebuildCount, 1);
      expect(state.unoptimizedChildRebuilds, 1);
      expect(state.optimizedChildRebuilds, 1);
      expect(state.selectWatchedRebuilds, 1);

      notifier.reset();
      state = container.read(rebuildTrackerProvider);
      expect(state.parentRebuildCount, 0);
      expect(state.unoptimizedChildRebuilds, 0);
    });
  });
}
