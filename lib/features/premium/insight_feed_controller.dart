import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/insights/insight_repository.dart';
import '../../core/models/insight.dart';

/// Watches a cook's reports and requests the first/current report immediately.
class InsightFeedController extends ChangeNotifier {
  InsightFeedController(this.repository, this.vendorId);
  final InsightRepository repository;
  final String vendorId;
  StreamSubscription<List<Insight>>? _subscription;
  bool _disposed = false;
  int _revision = 0;
  bool loading = true;
  bool generating = false;
  Object? loadError;
  Object? generationError;
  List<Insight> insights = const [];

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start() {
    if (_disposed) return;
    final revision = ++_revision;
    unawaited(_subscription?.cancel());
    loading = true;
    loadError = null;
    _notify();
    try {
      _subscription = repository
          .watchForVendor(vendorId)
          .listen(
            (reports) {
              if (_disposed || revision != _revision) return;
              insights =
                  reports
                      .where((report) => report.vendorId == vendorId)
                      .toList()
                    ..sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
              loading = false;
              loadError = null;
              _notify();
            },
            onError: (Object error) {
              if (_disposed || revision != _revision) return;
              loading = false;
              loadError = error;
              insights = const [];
              _notify();
            },
          );
    } catch (error) {
      loading = false;
      loadError = error;
      insights = const [];
      _notify();
    }
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (_disposed || generating) return;
    generating = true;
    generationError = null;
    _notify();
    try {
      await repository.requestLatest(vendorId);
    } catch (error) {
      if (!_disposed) generationError = error;
    } finally {
      if (!_disposed) {
        generating = false;
        _notify();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
