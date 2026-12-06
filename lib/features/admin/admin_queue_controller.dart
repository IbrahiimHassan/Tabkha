import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/dishes/dish_repository.dart';
import '../../core/models/models.dart';
import '../../core/users/user_repository.dart';
import '../../core/vendors/vendor_repository.dart';

enum QueueTab {
  pending(VerificationStatus.pending),
  approved(VerificationStatus.verified),
  rejected(VerificationStatus.rejected);

  const QueueTab(this.status);
  final VerificationStatus status;
}

/// One application card: the kitchen, who applied, and how many dishes.
class ApplicationEntry {
  const ApplicationEntry({
    required this.vendor,
    this.applicant,
    this.dishCount,
  });
  final Vendor vendor;

  /// Null when the users doc is missing or unreadable.
  final AppUser? applicant;

  /// Null while unknown.
  final int? dishCount;
}

/// Kitchen-name order (vendor docs have no submission timestamp yet), then
/// search by kitchen or applicant name, case-insensitively.
List<ApplicationEntry> filterApplications(
  Iterable<ApplicationEntry> entries,
  String query,
) {
  final q = query.trim().toLowerCase();
  final out = entries
      .where(
        (e) =>
            q.isEmpty ||
            e.vendor.kitchenName.toLowerCase().contains(q) ||
            (e.applicant?.name.toLowerCase().contains(q) ?? false),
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

/// State for the admin application queue (AL-2): live lists per status.
class AdminQueueController extends ChangeNotifier {
  AdminQueueController({
    required this.vendors,
    required this.users,
    required this.dishes,
  });

  final VendorRepository vendors;
  final UserRepository users;
  final DishRepository dishes;

  final Map<QueueTab, List<Vendor>> _vendors = {};
  final Map<String, AppUser?> _applicants = {};
  final Map<String, int?> _dishCounts = {};
  final Set<String> _fetching = {};
  final List<StreamSubscription<List<Vendor>>> _subs = [];
  bool _failed = false;
  bool _disposed = false;

  String query = '';

  bool get loading => !_failed && _vendors.length < QueueTab.values.length;
  bool get failed => _failed && _vendors.length < QueueTab.values.length;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _vendors.clear();
    _failed = false;
    _notify();
    for (final tab in QueueTab.values) {
      _subs.add(
        vendors
            .watchByStatus(tab.status)
            .listen(
              (list) {
                _vendors[tab] = list;
                for (final v in list) {
                  _fetchDetails(v.uid);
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
  }

  void retry() {
    _applicants.clear();
    _dishCounts.clear();
    start();
  }

  void setQuery(String q) {
    if (q == query) return;
    query = q;
    _notify();
  }

  int count(QueueTab tab) => _vendors[tab]?.length ?? 0;

  List<ApplicationEntry> entries(QueueTab tab) => filterApplications(
    (_vendors[tab] ?? const <Vendor>[]).map(
      (v) => ApplicationEntry(
        vendor: v,
        applicant: _applicants[v.uid],
        dishCount: _dishCounts[v.uid],
      ),
    ),
    query,
  );

  Future<void> _fetchDetails(String uid) async {
    if (_applicants.containsKey(uid) || !_fetching.add(uid)) return;
    AppUser? user;
    int? dishCount;
    try {
      user = await users.get(uid);
    } catch (_) {
      user = null; // Card shows "Unknown applicant".
    }
    try {
      dishCount = (await dishes.watchByVendor(uid).first).length;
    } catch (_) {
      dishCount = null; // Card leaves the dish count out.
    }
    _fetching.remove(uid);
    if (_disposed) return;
    _applicants[uid] = user;
    _dishCounts[uid] = dishCount;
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
