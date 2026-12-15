import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../home_filter.dart';
import '../widgets/home_labels.dart';
import '../widgets/shared_widgets.dart' show PhotoThumb;

/// What the map shows: the cooks currently on Home (so Home's filters apply),
/// and where the customer is.
class NearbyMapArgs {
  const NearbyMapArgs({
    required this.cooks,
    this.center,
    this.usingDefaultLocation = false,
    this.listenable,
    this.latest,
    this.nearKm = 10,
    this.loadFarther,
  });

  /// Cooks closer than this are the "near" ones (strong pins).
  final double nearKm;

  /// Loads verified cooks farther away too; they get grey pins.
  final Future<List<CookCard>> Function()? loadFarther;

  /// Home passes itself here, so the map follows Home while it is open: cooks
  /// that finish loading (or a refresh) after the map was opened still appear.
  final Listenable? listenable;

  /// Reads the current values when [listenable] fires.
  final NearbyMapArgs Function()? latest;

  final List<CookCard> cooks;
  final GeoPoint2? center;

  /// The GPS was unavailable, so [center] is only a default point in Cairo.
  final bool usingDefaultLocation;
}

/// Verified cooks on an OpenStreetMap map. Tap a pin for a summary, then open
/// the kitchen. No API key is needed; tiles come from tile.openstreetmap.org.
class NearbyMapScreen extends StatefulWidget {
  const NearbyMapScreen({super.key, required this.args, this.tileProvider});

  final NearbyMapArgs args;

  /// Tests pass a fake so no network is used.
  final TileProvider? tileProvider;

  @override
  State<NearbyMapScreen> createState() => _NearbyMapScreenState();
}

class _NearbyMapScreenState extends State<NearbyMapScreen> {
  final _map = MapController();
  String? _selectedId;
  bool _mapReady = false;
  String _shownCooks = '';
  List<CookCard> _farther = const [];

  NearbyMapArgs get _args => widget.args.latest?.call() ?? widget.args;

  @override
  void initState() {
    super.initState();
    widget.args.listenable?.addListener(_onSourceChanged);
    _loadFarther();
    _shownCooks = _cookIds();
  }

  Future<void> _loadFarther() async {
    final load = widget.args.loadFarther;
    if (load == null) return;
    try {
      final all = await load();
      if (!mounted) return;
      final near = {for (final c in _args.cooks) c.vendor.uid};
      setState(
        () => _farther = [
          for (final c in all)
            if (!near.contains(c.vendor.uid)) c,
        ],
      );
      _onSourceChanged();
    } catch (_) {
      // The grey pins are a bonus; the near ones are already on the map.
    }
  }

  /// Near cooks first, then the farther ones that are not already near.
  List<CookCard> get _allCooks {
    final near = {for (final c in _args.cooks) c.vendor.uid};
    return [
      ..._args.cooks,
      for (final c in _farther)
        if (!near.contains(c.vendor.uid)) c,
    ];
  }

  @override
  void dispose() {
    widget.args.listenable?.removeListener(_onSourceChanged);
    _map.dispose();
    super.dispose();
  }

  String _cookIds() =>
      (_allCooks.map((c) => c.vendor.uid).toList()..sort()).join(',');

  /// Home loaded or refreshed: redraw the pins, and zoom to the new set.
  void _onSourceChanged() {
    if (!mounted) return;
    final ids = _cookIds();
    setState(() {
      if (_selected == null) _selectedId = null;
    });
    if (ids != _shownCooks) {
      _shownCooks = ids;
      if (_mapReady) _refit();
    }
  }

  void _refit() {
    final points = _points();
    if (points.isEmpty) return;
    if (points.length == 1) {
      _map.move(points.first, 14);
    } else {
      _map.fitCamera(
        CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.all(56),
          maxZoom: 15,
        ),
      );
    }
  }

  List<LatLng> _points() {
    final a = _args;
    final points = [for (final c in _allCooks) _pos(c)];
    final here = a.center;
    if (!a.usingDefaultLocation && here != null) {
      points.add(LatLng(here.lat, here.lng));
    }
    return points;
  }

  CookCard? get _selected {
    for (final c in _allCooks) {
      if (c.vendor.uid == _selectedId) return c;
    }
    return null;
  }

  LatLng _pos(CookCard c) => LatLng(c.vendor.geo.lat, c.vendor.geo.lng);

  MapOptions _options() {
    final a = _args;
    final points = _points();
    void ready() => _mapReady = true;
    if (points.length >= 2) {
      return MapOptions(
        initialCameraFit: CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.all(56),
          maxZoom: 15,
        ),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onMapReady: ready,
        onTap: (_, _) => setState(() => _selectedId = null),
      );
    }
    final single = points.isNotEmpty
        ? points.first
        : LatLng(
            (a.center ?? kCairoDefault).lat,
            (a.center ?? kCairoDefault).lng,
          );
    return MapOptions(
      initialCenter: single,
      initialZoom: _allCooks.isNotEmpty ? 14 : 11,
      interactionOptions: const InteractionOptions(
        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
      ),
      onMapReady: ready,
      onTap: (_, _) => setState(() => _selectedId = null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final args = _args;
    final cooks = args.cooks;
    final here = args.center;
    final selected = _selected;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        leading: context.canPop()
            ? const BackButton(key: Key('map-back'))
            : null,
        title: Text(l.mapTitle),
      ),
      body: Stack(
        children: [
          FlutterMap(
            key: const Key('nearby-map'),
            mapController: _map,
            options: _options(),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.tabkha.tabkha',
                tileProvider: widget.tileProvider ?? _providedTiles(context),
              ),
              if (!args.usingDefaultLocation && here != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      key: const Key('map-you'),
                      point: LatLng(here.lat, here.lng),
                      width: 28,
                      height: 28,
                      child: Semantics(
                        label: l.mapYouAreHere,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.card, width: 3),
                            boxShadow: const [
                              BoxShadow(blurRadius: 4, color: Colors.black26),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Farther cooks first, so the near ones are drawn on top.
                  for (final c in [
                    ...cooks.where((c) => c.distanceKm > args.nearKm),
                    ..._farther.where(
                      (f) => !cooks.any((n) => n.vendor.uid == f.vendor.uid),
                    ),
                    ...cooks.where((c) => c.distanceKm <= args.nearKm),
                  ])
                    Marker(
                      key: ValueKey('map-pin-${c.vendor.uid}'),
                      point: _pos(c),
                      width: 150,
                      height: 78,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _selectedId = c.vendor.uid),
                        child: _CookMarker(
                          card: c,
                          selected: c.vendor.uid == _selectedId,
                          near: c.distanceKm <= args.nearKm,
                        ),
                      ),
                    ),
                ],
              ),
              SimpleAttributionLayer(
                builder: (_) => const Text('© OpenStreetMap contributors'),
              ),
            ],
          ),
          if (args.usingDefaultLocation)
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Material(
                key: const Key('map-default-note'),
                color: AppColors.card,
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.location_off_outlined,
                        size: 18,
                        color: AppColors.outline,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l.mapDefaultLocation,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_allCooks.isEmpty)
            Center(
              child: Material(
                key: const Key('map-empty'),
                color: AppColors.card,
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l.mapNoCooks),
                ),
              ),
            ),
          if (_farther.isNotEmpty)
            Positioned(
              top: args.usingDefaultLocation ? 68 : 8,
              left: 12,
              child: Material(
                key: const Key('map-legend'),
                color: AppColors.card,
                elevation: 2,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 18,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l.mapFartherLegend(args.nearKm.round()),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (selected != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 16,
              child: _CookSummary(card: selected),
            ),
        ],
      ),
    );
  }
}

/// A cook on the map: a label with the cook's photo and kitchen name, joined
/// by a straight line to the exact spot (the dot at the bottom).
class _CookMarker extends StatelessWidget {
  const _CookMarker({
    required this.card,
    required this.selected,
    required this.near,
  });
  final CookCard card;
  final bool selected;
  final bool near;

  /// The kitchen photo, else the photo of one of the cook's dishes.
  String? get _photo {
    final v = card.vendor;
    if (v.kitchenPhotoUrls.isNotEmpty) return v.kitchenPhotoUrls.first;
    for (final d in card.dishes) {
      if (d.photoUrl != null && d.photoUrl!.isNotEmpty) return d.photoUrl;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.primary
        : (near ? AppColors.herb : Colors.grey);
    // Bottom-aligned: the dot's centre sits exactly on the kitchen's location.
    return Align(
      alignment: Alignment.bottomCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: AppColors.card,
            elevation: selected ? 6 : 3,
            shape: StadiumBorder(
              side: BorderSide(color: color, width: selected ? 2.5 : 1.5),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(3, 3, 10, 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: PhotoThumb(
                      key: Key('map-photo-${card.vendor.uid}'),
                      url: _photo,
                      width: 34,
                      height: 34,
                      icon: Icons.soup_kitchen_outlined,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      card.vendor.kitchenName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // The straight line down to the exact spot, ending in a dot.
          Container(
            key: Key('map-line-${card.vendor.uid}'),
            width: 2,
            height: 18,
            color: color,
          ),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
          const SizedBox(height: 5),
        ],
      ),
    );
  }
}

class _CookSummary extends StatelessWidget {
  const _CookSummary({required this.card});
  final CookCard card;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final rating = card.rating;
    return Material(
      key: const Key('map-summary'),
      color: AppColors.card,
      elevation: 4,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    card.vendor.kitchenName,
                    style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      distanceText(l, card.distanceKm),
                      if (rating != null)
                        '★ ${l.homeRating(formatNumber(l, rating), card.ratingCount)}',
                    ].join(' • '),
                    style: t.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              key: const Key('map-open-kitchen'),
              onPressed: () => context.pushNamed(
                AppRoutes.cookProfile,
                pathParameters: {'vendorId': card.vendor.uid},
                extra: card.distanceKm,
              ),
              child: Text(l.mapViewKitchen),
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
