import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/main.dart';
import 'package:testing_lab/telemetry_service.dart';

void main() {
  group('TelemetryService - Unit & Verifikasi Privasi Telemetri', () {
    setUp(() {
      TelemetryService.instance.clearLogs();
    });

    test('Layanan Telemetri dapat diinisialisasi dalam mode simulasi lokal tanpa error', () async {
      await TelemetryService.instance.initialize(enableFirebase: false);
      expect(TelemetryService.instance.logsNotifier.value, isNotEmpty);
      expect(
        TelemetryService.instance.logsNotifier.value.first,
        contains('Mode Telemetri: Local Testing Mock'),
      );
    });

    test('Mencatat event Analytics non-sensitif (beta_feedback_sent) dengan parameter aman', () async {
      await TelemetryService.instance.logBetaFeedbackSent(
        screenName: 'home',
        feedbackCategory: 'user_flow_testing',
      );

      final logs = TelemetryService.instance.logsNotifier.value;
      expect(logs, isNotEmpty);
      expect(logs.first, contains('beta_feedback_sent'));
      expect(logs.first, contains('screen: home'));
      expect(logs.first, contains('category: user_flow_testing'));

      // Verifikasi tidak ada kebocoran kredensial atau PII
      expect(logs.first.contains('password'), isFalse);
      expect(logs.first.contains('token'), isFalse);
      expect(logs.first.contains('@'), isFalse);
    });

    test('Mencatat event Analytics non-sensitif (task_created) dengan parameter agregat', () async {
      await TelemetryService.instance.logTaskAdded(currentTaskCount: 3);

      final logs = TelemetryService.instance.logsNotifier.value;
      expect(logs, isNotEmpty);
      expect(logs.first, contains('task_created'));
      expect(logs.first, contains('total_tasks: 3'));
    });

    test(
      'Mencatat error non-fatal buatan untuk verifikasi laporan Crashlytics',
      () async {
        await TelemetryService.instance.recordNonFatalTestError(
          message: 'Simulasi kegagalan network sementara pada beta',
        );

        final logs = TelemetryService.instance.logsNotifier.value;
        expect(logs, isNotEmpty);
        expect(
          logs.first,
          contains('Mengirim Non-Fatal Error Uji ke Crashlytics'),
        );
        expect(
          logs.first,
          contains('Simulasi kegagalan network sementara pada beta'),
        );
      },
    );

    test('Pembersihan audit log telemetri berfungsi dengan benar', () async {
      await TelemetryService.instance.logBetaFeedbackSent(
        screenName: 'dashboard',
      );
      expect(TelemetryService.instance.logsNotifier.value, isNotEmpty);

      TelemetryService.instance.clearLogs();
      expect(TelemetryService.instance.logsNotifier.value, isEmpty);
    });
  });

  group('Pengujian Widget - Panel Telemetri & Interaksi Monitoring', () {
    setUp(() {
      TelemetryService.instance.clearLogs();
    });

    testWidgets('menampilkan komponen panel telemetri pada tampilan utama', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());

      expect(
        find.text('Panel Pengujian Telemetri (Analytics & Crashlytics)'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('log-feedback-button')), findsOneWidget);
      expect(find.byKey(const Key('trigger-nonfatal-button')), findsOneWidget);
      expect(find.byKey(const Key('trigger-crash-button')), findsOneWidget);
    });

    testWidgets(
      'dapat memicu event Analytics beta_feedback_sent melalui tombol UI',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());

        // Tekan tombol log feedback
        await tester.tap(find.byKey(const Key('log-feedback-button')));
        await tester.pump(); // memicu snackbar

        expect(find.byType(SnackBar), findsOneWidget);
        expect(
          find.text('Event Analytics (beta_feedback_sent) berhasil dikirim!'),
          findsOneWidget,
        );

        // Verifikasi bahwa log audit lokal mencatat event tersebut
        expect(
          TelemetryService.instance.logsNotifier.value.any(
            (log) => log.contains('beta_feedback_sent'),
          ),
          isTrue,
        );

        await tester.pumpAndSettle();
      },
    );

    testWidgets('dapat memicu error non-fatal melalui tombol UI', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());

      await tester.tap(find.byKey(const Key('trigger-nonfatal-button')));
      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text('Error non-fatal uji berhasil dicatat ke Crashlytics!'),
        findsOneWidget,
      );

      expect(
        TelemetryService.instance.logsNotifier.value.any(
          (log) => log.contains('Mengirim Non-Fatal Error Uji ke Crashlytics'),
        ),
        isTrue,
      );

      await tester.pumpAndSettle();
    });
  });
}
