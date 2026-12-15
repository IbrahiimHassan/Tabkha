import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../services/location/device_location_source.dart';
import '../../discovery/home_filter.dart' show GeoPoint2, kCairoDefault;
import '../../discovery/location_source.dart';
import '../onboarding_controller.dart';

/// Onboarding step 1, second page: the cook drops a pin on the exact spot of
/// the kitchen. The address is read from the pin (never typed), and customers
/// within 10 km of the pin find the kitchen.
class OnboardingLocationScreen extends StatefulWidget {
  const OnboardingLocationScreen({super.key, this.location, this.tileProvider});

  /// Where the phone is. Defaults to the real GPS.
  final LocationSource? location;

  /// Tests pass a fake so no network is used.
  final TileProvider? tileProvider;

  @override
  State<OnboardingLocationScreen> createState() =>
      _OnboardingLocationScreenState();
}

class _OnboardingLocationScreenState extends State<OnboardingLocationScreen> {
  final _map = MapController();
  GeoPoint2? _pin;
  String? _address;
  bool _finding = false;
  bool _locating = false;
  int _lookup = 0; // ignores answers for a pin that has since moved

  @override
  void initState() {
    super.initState();
    final c = context.read<OnboardingController>();
    _pin = c.pinned;
    _address = c.address.isEmpty ? null : c.address;
    if (_pin == null) _useMyLocation(initial: true);
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _useMyLocation({bool initial = false}) async {
    setState(() => _locating = true);
    final source =
        widget.location ??
        _providedLocation(context) ??
        const DeviceLocationSource();
    final here = await source.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (here == null) {
      if (!initial) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).onboardingLocationUnavailable,
            ),
          ),
        );
      }
      return;
    }
    _map.move(LatLng(here.lat, here.lng), 17);
    await _place(here);
  }

  Future<void> _place(GeoPoint2 point) async {
    final ticket = ++_lookup;
    setState(() {
      _pin = point;
      _address = null;
      _finding = true;
    });
    final found = await context.read<OnboardingController>().addressFor(point);
    if (!mounted || ticket != _lookup) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _finding = false;
      _address =
          found ??
          l.onboardingLocationPinned(
            point.lat.toStringAsFixed(5),
            point.lng.toStringAsFixed(5),
          );
    });
  }

  void _next() {
    final pin = _pin;
    final address = _address;
    if (pin == null || address == null || _finding) return;
    context.read<OnboardingController>().setLocation(pin, address);
    context.pushNamed(AppRoutes.onboardingStep2);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final pin = _pin;
    final start = pin ?? kCairoDefault;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          key: const Key('onboarding-back'),
          tooltip: l.onboardingBack,
          icon: const BackButtonIcon(),
          onPressed: () => context.pop(),
        ),
        title: Text(
          l.onboardingStepOf(1, 3),
          key: const Key('onboarding-step-label'),
          style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.onboardingLocationTitle,
                    style: t.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l.onboardingLocationSub,
                    style: t.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    key: const Key('onboarding-map'),
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: LatLng(start.lat, start.lng),
                      initialZoom: pin == null ? 11 : 17,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onTap: (_, point) =>
                          _place(GeoPoint2(point.latitude, point.longitude)),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.tabkha.tabkha',
                        tileProvider:
                            widget.tileProvider ?? _providedTiles(context),
                      ),
                      if (pin != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              key: const Key('onboarding-pin'),
                              point: LatLng(pin.lat, pin.lng),
                              width: 56,
                              height: 64,
                              alignment: Alignment.topCenter,
                              child: Icon(
                                Icons.location_on,
                                size: 52,
                                color: AppColors.primary,
                                shadows: [
                                  Shadow(blurRadius: 4, color: Colors.black38),
                                ],
                              ),
                            ),
                          ],
                        ),
                      SimpleAttributionLayer(
                        builder: (_) =>
                            const Text('© OpenStreetMap contributors'),
                      ),
                    ],
                  ),
                  if (pin == null)
                    Positioned(
                      top: 8,
                      left: 12,
                      right: 12,
                      child: Material(
                        key: const Key('onboarding-map-hint'),
                        color: AppColors.card,
                        elevation: 2,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.touch_app_outlined,
                                size: 18,
                                color: AppColors.outline,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l.onboardingLocationHint,
                                  style: t.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: FloatingActionButton.small(
                      key: const Key('onboarding-my-location'),
                      tooltip: l.onboardingLocationUse,
                      backgroundColor: AppColors.card,
                      foregroundColor: AppColors.primary,
                      onPressed: _locating ? null : () => _useMyLocation(),
                      child: _locating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (pin != null) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _finding
                                ? l.onboardingLocationFinding
                                : _address ?? '',
                            key: const Key('onboarding-address'),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  LoadingButton(
                    key: const Key('onboarding-next'),
                    label: l.onboardingNext,
                    loading: _finding,
                    onPressed: pin == null || _address == null ? null : _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The app-wide tile source (null = OpenStreetMap over the network).
TileProvider? _providedTiles(BuildContext context) {
  try {
    return context.read<TileProvider?>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// The app-wide location source (null = the real GPS).
LocationSource? _providedLocation(BuildContext context) {
  try {
    return context.read<LocationSource?>();
  } on ProviderNotFoundException {
    return null;
  }
}
