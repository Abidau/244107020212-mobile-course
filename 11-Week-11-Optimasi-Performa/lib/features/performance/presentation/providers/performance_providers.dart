import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State model untuk mendemonstrasikan fine-grained reactivity via Riverpod `.select()`
class OptimizationMetrics {
  const OptimizationMetrics({
    this.counter = 0,
    this.statusText = 'Siap',
    this.themeMode = 'Sistem',
    this.filterCategory = 'Semua',
  });

  final int counter;
  final String statusText;
  final String themeMode;
  final String filterCategory;

  OptimizationMetrics copyWith({
    int? counter,
    String? statusText,
    String? themeMode,
    String? filterCategory,
  }) {
    return OptimizationMetrics(
      counter: counter ?? this.counter,
      statusText: statusText ?? this.statusText,
      themeMode: themeMode ?? this.themeMode,
      filterCategory: filterCategory ?? this.filterCategory,
    );
  }
}

/// Notifier pengelola state metrik optimasi performa
class OptimizationMetricsNotifier extends StateNotifier<OptimizationMetrics> {
  OptimizationMetricsNotifier() : super(const OptimizationMetrics());

  void incrementCounter() {
    state = state.copyWith(
      counter: state.counter + 1,
      // Status sengaja tidak diubah untuk membuktikan widget yang mendengarkan
      // statusText via .select() TIDAK akan ter-rebuild!
    );
  }

  void updateStatus(String newStatus) {
    state = state.copyWith(statusText: newStatus);
  }

  void updateCategory(String newCategory) {
    state = state.copyWith(filterCategory: newCategory);
  }

  void reset() {
    state = const OptimizationMetrics();
  }
}

/// Provider utama untuk metrik optimasi
final optimizationMetricsProvider =
    StateNotifierProvider<OptimizationMetricsNotifier, OptimizationMetrics>(
  (ref) => OptimizationMetricsNotifier(),
);

/// State tracker untuk menghitung frekuensi rebuild widget
class RebuildTrackerState {
  const RebuildTrackerState({
    this.parentRebuildCount = 0,
    this.unoptimizedChildRebuilds = 0,
    this.optimizedChildRebuilds = 0,
    this.selectWatchedRebuilds = 0,
    this.unselectedWatchedRebuilds = 0,
  });

  final int parentRebuildCount;
  final int unoptimizedChildRebuilds;
  final int optimizedChildRebuilds;
  final int selectWatchedRebuilds;
  final int unselectedWatchedRebuilds;

  RebuildTrackerState copyWith({
    int? parentRebuildCount,
    int? unoptimizedChildRebuilds,
    int? optimizedChildRebuilds,
    int? selectWatchedRebuilds,
    int? unselectedWatchedRebuilds,
  }) {
    return RebuildTrackerState(
      parentRebuildCount: parentRebuildCount ?? this.parentRebuildCount,
      unoptimizedChildRebuilds:
          unoptimizedChildRebuilds ?? this.unoptimizedChildRebuilds,
      optimizedChildRebuilds:
          optimizedChildRebuilds ?? this.optimizedChildRebuilds,
      selectWatchedRebuilds:
          selectWatchedRebuilds ?? this.selectWatchedRebuilds,
      unselectedWatchedRebuilds:
          unselectedWatchedRebuilds ?? this.unselectedWatchedRebuilds,
    );
  }
}

class RebuildTrackerNotifier extends StateNotifier<RebuildTrackerState> {
  RebuildTrackerNotifier() : super(const RebuildTrackerState());

  void recordParentRebuild() {
    state = state.copyWith(parentRebuildCount: state.parentRebuildCount + 1);
  }

  void recordUnoptimizedRebuild() {
    state = state.copyWith(
      unoptimizedChildRebuilds: state.unoptimizedChildRebuilds + 1,
    );
  }

  void recordOptimizedRebuild() {
    state = state.copyWith(
      optimizedChildRebuilds: state.optimizedChildRebuilds + 1,
    );
  }

  void recordSelectWatchedRebuild() {
    state = state.copyWith(
      selectWatchedRebuilds: state.selectWatchedRebuilds + 1,
    );
  }

  void recordUnselectedWatchedRebuild() {
    state = state.copyWith(
      unselectedWatchedRebuilds: state.unselectedWatchedRebuilds + 1,
    );
  }

  void reset() {
    state = const RebuildTrackerState();
  }
}

final rebuildTrackerProvider =
    StateNotifierProvider<RebuildTrackerNotifier, RebuildTrackerState>(
  (ref) => RebuildTrackerNotifier(),
);
