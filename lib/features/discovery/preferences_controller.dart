import 'package:flutter/foundation.dart';

import '../../core/models/models.dart';
import '../../core/preferences/preferences_repository.dart';
import 'home_filter.dart';

enum PrefsStatus { loading, ready, error }

/// Draft of the customer's saved preferences (AL-5).
class PreferencesController extends ChangeNotifier {
  PreferencesController({required this.repository, required this.uid});

  final PreferencesRepository repository;
  final String uid;

  PrefsStatus status = PrefsStatus.loading;
  bool saving = false;

  Set<String> preferredTags = {};
  Set<String> avoidAllergens = {};

  /// Null = no limit (the slider ends).
  double? budgetMin;
  double? budgetMax;
  double maxDistanceKm = HomeFilters.defaultDistanceKm;

  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  static String _norm(String s) => s.trim().toLowerCase();

  Future<void> load() async {
    status = PrefsStatus.loading;
    _notify();
    try {
      final p = await repository.get(uid);
      if (_disposed) return;
      if (p != null) {
        preferredTags = p.preferredTags
            .map(_norm)
            .where((t) => t.isNotEmpty)
            .toSet();
        // Older docs have a single diet: carry it over as a preferred tag.
        if (p.diet != null && p.diet!.trim().isNotEmpty) {
          preferredTags.add(_norm(p.diet!));
        }
        avoidAllergens = p.avoidAllergens.map(_norm).toSet();
        budgetMin = p.budgetMin;
        budgetMax = p.budget;
        maxDistanceKm = (p.maxDistance ?? HomeFilters.defaultDistanceKm)
            .clamp(kDistanceSliderMin, kDistanceSliderMax)
            .toDouble();
      }
      status = PrefsStatus.ready;
    } catch (_) {
      if (_disposed) return;
      status = PrefsStatus.error;
    }
    _notify();
  }

  void togglePreferred(String tag) {
    if (!preferredTags.remove(tag)) preferredTags.add(tag);
    _notify();
  }

  void toggleAllergen(String a) {
    if (!avoidAllergens.remove(a)) avoidAllergens.add(a);
    _notify();
  }

  void setBudget(double? min, double? max) {
    budgetMin = min;
    budgetMax = max;
    _notify();
  }

  void setDistance(double km) {
    maxDistanceKm = km
        .clamp(kDistanceSliderMin, kDistanceSliderMax)
        .roundToDouble();
    _notify();
  }

  /// What would be saved. The single `diet` is cleared: "I prefer" replaces it.
  Preferences toPreferences() => Preferences(
    uid: uid,
    diet: null,
    preferredTags: preferredTags.toList()..sort(),
    avoidAllergens: avoidAllergens.toList()..sort(),
    budgetMin: budgetMin,
    budget: budgetMax,
    maxDistance: maxDistanceKm,
  );

  /// Returns true when saved.
  Future<bool> save() async {
    if (saving || status != PrefsStatus.ready) return false;
    saving = true;
    _notify();
    try {
      await repository.save(toPreferences());
      return true;
    } catch (_) {
      return false;
    } finally {
      saving = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
