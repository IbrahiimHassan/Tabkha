import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tabkha/core/insights/insight_repository.dart';
import 'package:tabkha/core/models/insight.dart';
import 'package:tabkha/features/premium/insight_feed_controller.dart';

class _Insights extends Fake implements InsightRepository {
  final reports = StreamController<List<Insight>>.broadcast();
  final requests = <String>[];
  Completer<void>? gate;
  Object? requestError;
  Object? watchError;

  @override
  Stream<List<Insight>> watchForVendor(String vendorId) {
    if (watchError != null) throw watchError!;
    return reports.stream;
  }

  @override
  Future<void> requestLatest(String vendorId) async {
    requests.add(vendorId);
    await gate?.future;
    if (requestError != null) throw requestError!;
  }
}

Insight _report(int day, {String vendorId = 'cook', String text = 'Report'}) =>
    Insight(
      vendorId: vendorId,
      weekOf: DateTime.utc(2026, 12, day),
      text: text,
    );

Future<void> _tick() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'a newly generated weekly recap outranks an older instant snapshot',
    () async {
      final repository = _Insights();
      final controller = InsightFeedController(repository, 'cook')..start();
      addTearDown(repository.reports.close);
      addTearDown(controller.dispose);
      repository.reports.add([
        Insight(
          vendorId: 'cook',
          weekOf: DateTime.utc(2026, 12, 13),
          text: 'Older instant',
          metrics: const {'generatedAt': '2026-12-13T12:00:00Z'},
        ),
        Insight(
          vendorId: 'cook',
          weekOf: DateTime.utc(2026, 12, 7),
          text: 'Fresh weekly',
          metrics: const {'generatedAt': '2026-12-14T07:00:00Z'},
        ),
      ]);
      await _tick();
      expect(controller.insights.first.text, 'Fresh weekly');
    },
  );
  test(
    'start requests a report immediately and scopes sorted stream results',
    () async {
      final repository = _Insights();
      final controller = InsightFeedController(repository, 'cook');
      addTearDown(repository.reports.close);
      addTearDown(controller.dispose);

      controller.start();
      expect(repository.requests, ['cook']);
      expect(controller.loading, true);
      repository.reports.add([
        _report(8, vendorId: 'other-cook', text: 'Private report'),
        _report(1),
        _report(7),
      ]);
      await _tick();

      expect(controller.loading, false);
      expect(controller.generating, false);
      expect(controller.insights.map((report) => report.weekOf.day), [7, 1]);
      expect(
        controller.insights.every((report) => report.vendorId == 'cook'),
        true,
      );
      expect(controller.generationError, isNull);
    },
  );

  test(
    'generation failure retains cached reports and retry waits for the stream',
    () async {
      final failure = StateError('model unavailable');
      final repository = _Insights()..requestError = failure;
      final controller = InsightFeedController(repository, 'cook');
      addTearDown(repository.reports.close);
      addTearDown(controller.dispose);

      controller.start();
      repository.reports.add([_report(1, text: 'Previous week')]);
      await _tick();
      expect(controller.generationError, same(failure));
      expect(controller.insights.single.text, 'Previous week');

      repository.requestError = null;
      await controller.refresh();
      expect(repository.requests, ['cook', 'cook']);
      expect(controller.generationError, isNull);
      expect(controller.insights.single.text, 'Previous week');
      repository.reports.add([_report(9, text: 'New current report')]);
      await _tick();
      expect(controller.insights.single.text, 'New current report');
    },
  );

  test(
    'overlapping first-load and refresh requests share one generation',
    () async {
      final repository = _Insights()..gate = Completer<void>();
      final controller = InsightFeedController(repository, 'cook');
      addTearDown(repository.reports.close);
      addTearDown(controller.dispose);

      controller.start();
      expect(controller.generating, true);
      await controller.refresh();
      await controller.refresh();
      expect(repository.requests, ['cook']);
      repository.gate!.complete();
      await _tick();
      expect(controller.generating, false);
    },
  );

  test(
    'watch failures clear reports and a restarted stream recovers',
    () async {
      final repository = _Insights();
      final controller = InsightFeedController(repository, 'cook');
      addTearDown(repository.reports.close);
      addTearDown(controller.dispose);

      controller.start();
      repository.reports.add([_report(7)]);
      await _tick();
      final failure = StateError('permission lost');
      repository.reports.addError(failure);
      await _tick();
      expect(controller.insights, isEmpty);
      expect(controller.loadError, same(failure));

      controller.start();
      repository.reports.add([_report(9)]);
      await _tick();
      expect(controller.loading, false);
      expect(controller.loadError, isNull);
      expect(controller.insights.single.weekOf.day, 9);
    },
  );

  test(
    'a synchronous watch failure is recoverable without fabricating data',
    () async {
      final failure = StateError('cannot subscribe');
      final repository = _Insights()..watchError = failure;
      final controller = InsightFeedController(repository, 'cook');
      addTearDown(repository.reports.close);
      addTearDown(controller.dispose);

      controller.start();
      await _tick();
      expect(controller.loading, false);
      expect(controller.loadError, same(failure));
      expect(controller.insights, isEmpty);
      repository.watchError = null;
      controller.start();
      repository.reports.add([_report(9)]);
      await _tick();
      expect(controller.loadError, isNull);
      expect(controller.insights, hasLength(1));
    },
  );

  test(
    'a disposed account scope ignores late generation and stream results',
    () async {
      final repository = _Insights()..gate = Completer<void>();
      final controller = InsightFeedController(repository, 'previous-cook');
      addTearDown(repository.reports.close);
      var notifications = 0;
      controller.addListener(() => notifications++);
      controller.start();
      final beforeDispose = notifications;
      controller.dispose();

      repository.gate!.completeError(StateError('late response'));
      repository.reports.add([_report(9, vendorId: 'previous-cook')]);
      await _tick();
      await controller.refresh();
      expect(repository.requests, ['previous-cook']);
      expect(notifications, beforeDispose);
      expect(controller.insights, isEmpty);
    },
  );
}
