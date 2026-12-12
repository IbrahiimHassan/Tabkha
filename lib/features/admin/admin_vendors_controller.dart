import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/vendor_stats/vendor_stats_repository.dart';
import '../../core/vendors/vendor_repository.dart';
import 'verification_writer.dart';

/// All = verified + suspended. Pending and rejected kitchens live in the
/// Applications queue (AL-2).
enum VendorsTab { all, verified, suspended }

class VendorEntry {
  const VendorEntry({required this.vendor, this.stats});
  final Vendor vendor;

  /// Null when there are no stats yet (shown as "New").
  final VendorStats? stats;

  bool get canSuspend =>
      vendor.verificationStatus == VerificationStatus.verified;
  bool get canReinstate =>
      vendor.verificationStatus == VerificationStatus.suspended;
}

/// Name order; search matches kitchen name or address, case-insensitively.
List<VendorEntry> filterVendors(Iterable<VendorEntry> entries, String query) {
  final q = query.trim().toLowerCase();
  final out = entries
      .where(
        (e) =>
            q.isEmpty ||
            e.vendor.kitchenName.toLowerCase().contains(q) ||
            e.vendor.address.toLowerCase().contains(q),
      )
      .toList();
  out.sort((a, b) {
    final c = a.vendor.kitchenName.toLowerCase().compareTo(
      b.vendor.kitchenName.toLowerCase(),
    );
    return c != 0 ? c : a.vendor.uid.compareTo(b.vendor.uid);
  });
  return out;
}

/// State for the admin vendors list (AL-3).
class AdminVendorsController extends ChangeNotifier {
  AdminVendorsController({
    required this.vendors,
    required this.stats,
    required this.writer,
  });

  final VendorRepository vendors;
  final VendorStatsRepository stats;
  final VerificationWriter writer;

  List<Vendor>? _verified;
  List<Vendor>? _suspended;
  final Map<String, VendorStats?> _stats = {};
  final Set<String> _fetching = {};
  final List<StreamSubscription<List<Vendor>>> _subs = [];
  bool _failed = false;
  bool _disposed = false;

  String query = '';

  /// Vendor whose card is expanded, if any.
  String? expanded;

  /// Vendor with a suspend/reinstate write in flight.
  String? saving;

  bool get loading => !_failed && (_verified == null || _suspended == null);
  bool get failed => _failed && (_verified == null || _suspended == null);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _verified = null;
    _suspended = null;
    _failed = false;
    _notify();
    void listen(VerificationStatus status, void Function(List<Vendor>) set) {
      _subs.add(
        vendors
            .watchByStatus(status)
            .listen(
              (list) {
                set(list);
                for (final v in list) {
                  _fetchStats(v.uid);
                }
                _notify();
              },
              onError: (Object _) {
                _failed = true;
                _notify();
              },
            ),
      );
    }

    listen(VerificationStatus.verified, (l) => _verified = l);
    listen(VerificationStatus.suspended, (l) => _suspended = l);
  }

  void retry() {
    _stats.clear();
    start();
  }

  void setQuery(String q) {
    if (q == query) return;
    query = q;
    _notify();
  }

  void toggle(String uid) {
    expanded = expanded == uid ? null : uid;
    _notify();
  }

  List<Vendor> _list(VendorsTab tab) => switch (tab) {
    VendorsTab.all => [...?_verified, ...?_suspended],
    VendorsTab.verified => _verified ?? const [],
    VendorsTab.suspended => _suspended ?? const [],
  };

  int count(VendorsTab tab) => _list(tab).length;

  List<VendorEntry> entries(VendorsTab tab) => filterVendors(
    _list(tab).map((v) => VendorEntry(vendor: v, stats: _stats[v.uid])),
    query,
  );

  /// Returns true when saved. Only a verified cook can be suspended.
  Future<bool> suspend(Vendor v) => _write(
    v,
    allowed: v.verificationStatus == VerificationStatus.verified,
    write: () => writer.suspend(v.uid),
  );

  /// Returns true when saved. Only a suspended cook can be reinstated.
  Future<bool> reinstate(Vendor v) => _write(
    v,
    allowed: v.verificationStatus == VerificationStatus.suspended,
    write: () => writer.reinstate(v.uid),
  );

  Future<bool> _write(
    Vendor v, {
    required bool allowed,
    required Future<void> Function() write,
  }) async {
    if (!allowed || saving != null) return false;
    saving = v.uid;
    _notify();
    try {
      await write();
      return true;
    } catch (_) {
      return false;
    } finally {
      saving = null;
      _notify();
    }
  }

  Future<void> _fetchStats(String uid) async {
    if (_stats.containsKey(uid) || !_fetching.add(uid)) return;
    VendorStats? s;
    try {
      s = await stats.get(uid);
    } catch (_) {
      s = null;
    }
    _fetching.remove(uid);
    if (_disposed) return;
    _stats[uid] = s;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
