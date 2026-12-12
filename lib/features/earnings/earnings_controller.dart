import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/ledger/ledger_repository.dart';
import '../../core/models/ledger_entry.dart';

enum EarningsPeriod { week, month, all }

class EarningsBucket {
  const EarningsBucket(this.date, this.net);
  final DateTime date;
  final double net;
}

class EarningsTotals {
  const EarningsTotals({
    required this.gross,
    required this.commission,
    required this.net,
    required this.orders,
  });

  final double gross;
  final double commission;
  final double net;
  final int orders;
}

class EarningsController extends ChangeNotifier {
  EarningsController({
    required this.repository,
    required this.vendorId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final LedgerRepository repository;
  final String vendorId;
  final DateTime Function() _now;
  StreamSubscription<List<LedgerEntry>>? _subscription;
  List<LedgerEntry> _entries = const [];
  bool _disposed = false;
  int _revision = 0;

  EarningsPeriod period = EarningsPeriod.all;
  bool loading = true;
  Object? error;

  DateTime get _today {
    final now = _now().toLocal();
    return DateTime(now.year, now.month, now.day);
  }

  List<EarningsBucket> get chartBuckets {
    final today = _today;
    final start = switch (period) {
      EarningsPeriod.week => DateTime(
        today.year,
        today.month,
        today.day - today.weekday + 1,
      ),
      EarningsPeriod.month => DateTime(today.year, today.month),
      EarningsPeriod.all => DateTime(today.year, today.month - 11),
    };
    final length = switch (period) {
      EarningsPeriod.week => 7,
      EarningsPeriod.month => DateTime(today.year, today.month + 1, 0).day,
      EarningsPeriod.all => 12,
    };
    return List.generate(length, (index) {
      final date = period == EarningsPeriod.all
          ? DateTime(start.year, start.month + index)
          : DateTime(start.year, start.month, start.day + index);
      final end = period == EarningsPeriod.all
          ? DateTime(date.year, date.month + 1)
          : DateTime(date.year, date.month, date.day + 1);
      final cents = _entries
          .where(
            (entry) =>
                !entry.createdAt.toLocal().isBefore(date) &&
                entry.createdAt.toLocal().isBefore(end),
          )
          .fold<int>(0, (sum, entry) => sum + (entry.net * 100).round());
      return EarningsBucket(date, cents / 100);
    });
  }

  double? get weekChangePercent {
    if (period != EarningsPeriod.week) return null;
    final today = _today;
    final end = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    final start = DateTime(end.year, end.month, end.day - 7);
    final previous = _entries
        .where(
          (entry) =>
              !entry.createdAt.toLocal().isBefore(start) &&
              entry.createdAt.toLocal().isBefore(end),
        )
        .fold<int>(0, (sum, entry) => sum + (entry.net * 100).round());
    if (previous <= 0) return null;
    return ((totals.net * 100).round() - previous) / previous * 100;
  }

  List<LedgerEntry> get entries {
    final today = _now().toLocal();
    final day = DateTime(today.year, today.month, today.day);
    final start = switch (period) {
      EarningsPeriod.week => DateTime(
        day.year,
        day.month,
        day.day - day.weekday + 1,
      ),
      EarningsPeriod.month => DateTime(day.year, day.month),
      EarningsPeriod.all => null,
    };
    final end = switch (period) {
      EarningsPeriod.week => DateTime(start!.year, start.month, start.day + 7),
      EarningsPeriod.month => DateTime(day.year, day.month + 1),
      EarningsPeriod.all => null,
    };
    return List.unmodifiable(
      _entries.where((entry) {
        final date = entry.createdAt.toLocal();
        return start == null || (!date.isBefore(start) && date.isBefore(end!));
      }),
    );
  }

  EarningsTotals get totals {
    var gross = 0;
    var commission = 0;
    var net = 0;
    final selected = entries;
    for (final entry in selected) {
      gross += (entry.gross * 100).round();
      commission += (entry.commission * 100).round();
      net += (entry.net * 100).round();
    }
    return EarningsTotals(
      gross: gross / 100,
      commission: commission / 100,
      net: net / 100,
      orders: selected.length,
    );
  }

  void selectPeriod(EarningsPeriod value) {
    if (_disposed || period == value) return;
    period = value;
    notifyListeners();
  }

  void start() {
    if (_disposed) return;
    final revision = ++_revision;
    unawaited(_subscription?.cancel());
    loading = true;
    error = null;
    _entries = const [];
    notifyListeners();
    try {
      _subscription = repository
          .watchForVendor(vendorId)
          .listen(
            (entries) {
              if (_disposed || revision != _revision) return;
              // Repository implementations cannot leak another cook's revenue.
              final unique = <String, LedgerEntry>{};
              for (final entry in entries.where(
                (e) => e.vendorId == vendorId,
              )) {
                unique.putIfAbsent(entry.orderId, () => entry);
              }
              _entries = unique.values.toList()
                ..sort((a, b) {
                  final date = b.createdAt.compareTo(a.createdAt);
                  return date == 0 ? a.orderId.compareTo(b.orderId) : date;
                });
              loading = false;
              error = null;
              notifyListeners();
            },
            onError: (Object failure) {
              if (_disposed || revision != _revision) return;
              loading = false;
              error = failure;
              _entries = const [];
              notifyListeners();
            },
          );
    } catch (failure) {
      loading = false;
      error = failure;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    ++_revision;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
