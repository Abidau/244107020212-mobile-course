import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

import 'firebase_options.dart';

/// Layanan Telemetri terpusat untuk logging Firebase Analytics & Crashlytics
/// yang dirancang sesuai standar privasi data (Privacy by Design / No PII).
class TelemetryService {
  TelemetryService._();
  static final TelemetryService instance = TelemetryService._();

  bool _isFirebaseInitialized = false;
  bool get isFirebaseInitialized => _isFirebaseInitialized;

  final ValueNotifier<List<String>> logsNotifier = ValueNotifier<List<String>>(
    [],
  );

  List<String> get logs => logsNotifier.value;

  void _addAuditLog(String logMessage) {
    final timestamp = DateTime.now().toIso8601String().substring(11, 19);
    final entry = '[$timestamp] $logMessage';
    logsNotifier.value = [entry, ...logsNotifier.value];
    if (kDebugMode) {
      debugPrint('[TelemetryAudit] $entry');
    }
  }

  void clearLogs() {
    logsNotifier.value = [];
  }

  /// Inisialisasi Firebase dan konfigurasi Crashlytics & Analytics
  Future<void> initialize({bool enableFirebase = true}) async {
    if (!enableFirebase) {
      _addAuditLog(
        'Mode Telemetri: Local Testing Mock (Firebase Dinonaktifkan)',
      );
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _isFirebaseInitialized = true;

      // Konfigurasi Crashlytics
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      // Hindari identifikasi pengguna dengan data pribadi (tanpa PII seperti email atau nama)
      await FirebaseCrashlytics.instance.setCustomKey('app_version', '1.1.0');
      await FirebaseCrashlytics.instance.setCustomKey('build_number', 2);
      await FirebaseCrashlytics.instance.setCustomKey(
        'environment',
        'internal_beta',
      );

      _addAuditLog(
        'Firebase Core, Crashlytics & Analytics berhasil diinisialisasi',
      );
    } catch (e) {
      _isFirebaseInitialized = false;
      _addAuditLog(
        'Inisialisasi Firebase fallback ke Telemetri Lokal (Simulasi): $e',
      );
    }
  }

  /// Mencatat error Flutter fatal melalui Crashlytics
  Future<void> recordFlutterError(FlutterErrorDetails details) async {
    _addAuditLog('FATAL FLUTTER ERROR: ${details.exceptionAsString()}');
    if (_isFirebaseInitialized) {
      try {
        await FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      } catch (e) {
        _addAuditLog('Gagal mengirim ke Crashlytics: $e');
      }
    }
  }

  /// Mencatat platform error / uncaught async error
  Future<void> recordPlatformError(
    Object error,
    StackTrace stack, {
    bool fatal = true,
  }) async {
    _addAuditLog('${fatal ? "FATAL" : "NON-FATAL"} PLATFORM ERROR: $error');
    if (_isFirebaseInitialized) {
      try {
        await FirebaseCrashlytics.instance.recordError(
          error,
          stack,
          fatal: fatal,
        );
      } catch (e) {
        _addAuditLog('Gagal mengirim ke Crashlytics: $e');
      }
    }
  }

  /// Mengirim error buatan non-fatal untuk menguji telemetri Crashlytics
  Future<void> recordNonFatalTestError({
    String message = 'Pengujian manual error non-fatal pada pengujian internal',
  }) async {
    final exception = Exception('TestNonFatalCrashlyticsException: $message');
    final stack = StackTrace.current;

    _addAuditLog('Mengirim Non-Fatal Error Uji ke Crashlytics: $message');
    if (_isFirebaseInitialized) {
      try {
        await FirebaseCrashlytics.instance.recordError(
          exception,
          stack,
          reason: 'Manual Non-Fatal Error Test (Release Gate Verification)',
          fatal: false,
        );
      } catch (e) {
        _addAuditLog('Pengecualian saat mengirim error ke Crashlytics: $e');
      }
    }
  }

  /// Memicu crash fatal buatan untuk pengujian perangkat beta
  Future<void> triggerFatalCrashTest() async {
    _addAuditLog(
      'PERINGATAN: Memicu simulasi fatal crash untuk uji Crashlytics',
    );
    if (_isFirebaseInitialized) {
      FirebaseCrashlytics.instance.crash();
    } else {
      throw StateError('Simulasi Fatal Crash untuk Pengujian Telemetri');
    }
  }

  /// Mencatat event Analytics non-sensitif (sesuai modul praktikum: beta_feedback_sent)
  Future<void> logBetaFeedbackSent({
    String screenName = 'home',
    String feedbackCategory = 'usability_test',
  }) async {
    _addAuditLog(
      'Mencatat Event Analytics: beta_feedback_sent (screen: $screenName, category: $feedbackCategory)',
    );

    if (_isFirebaseInitialized) {
      try {
        await FirebaseAnalytics.instance.logEvent(
          name: 'beta_feedback_sent',
          parameters: {
            'screen_name': screenName,
            'feedback_category': feedbackCategory,
          },
        );
      } catch (e) {
        _addAuditLog(
          'Pengecualian saat mengirim event ke Firebase Analytics: $e',
        );
      }
    }
  }

  /// Mencatat event Analytics non-sensitif saat pengguna menambahkan tugas
  Future<void> logTaskAdded({required int currentTaskCount}) async {
    _addAuditLog(
      'Mencatat Event Analytics: task_created (total_tasks: $currentTaskCount, screen: home)',
    );

    if (_isFirebaseInitialized) {
      try {
        await FirebaseAnalytics.instance.logEvent(
          name: 'task_created',
          parameters: {'screen_name': 'home', 'task_count': currentTaskCount},
        );
      } catch (e) {
        _addAuditLog('Pengecualian logEvent: $e');
      }
    }
  }
}
