import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../home_filter.dart';
import 'home_labels.dart';

const _cardRadius = BorderRadius.all(Radius.circular(16));

/// Shown above the content when the data comes from cache or is stale.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('home-offline-banner'),
        width: double.infinity,
        color: AppColors.surface,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l.homeOffline,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A rounded pill chip that opens one filter section.
class HomeFilterChip extends StatelessWidget {
  const HomeFilterChip({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active ? Colors.white : AppColors.onSurface;
    const shape = StadiumBorder();
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? AppColors.primary : Colors.white,
        shape: shape.copyWith(
          side: BorderSide(
            color: active ? AppColors.primary : AppColors.outlineVariant,
          ),
        ),
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 10, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 2),
                  ExcludeSemantics(
                    child: Icon(Icons.expand_more, size: 18, color: fg),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.url,
    required this.width,
    required this.height,
    this.icon = Icons.soup_kitchen_outlined,
  });
  final String? url;
  final double width;
  final double height;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: AppColors.surface,
      alignment: Alignment.center,
      child: Icon(icon, color: AppColors.herb, size: height * 0.4),
    );
    return SizedBox(
      width: width,
      height: height,
      child: url == null || url!.isEmpty
          ? placeholder
          : Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    this.icon,
    this.background = AppColors.mint,
    this.foreground = AppColors.primary,
  });
  final String text;
  final IconData? icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ),
      ],
    ),
  );
}

/// One verified cook in the list.
class CookTile extends StatelessWidget {
  const CookTile({super.key, required this.card, required this.onTap});
  final CookCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = card.vendor;
    final tags = card.topTags().map((t) => tagLabel(l, t)).join(' • ');
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.onSurfaceVariant,
    );
    return Material(
      color: Colors.white,
      borderRadius: _cardRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _Thumb(
                  url: v.kitchenPhotoUrls.isEmpty
                      ? null
                      : v.kitchenPhotoUrls.first,
                  width: 76,
                  height: 76,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            v.kitchenName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _Pill(text: l.homeVerified, icon: Icons.check),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 18,
                          color: AppColors.saffron,
                        ),
                        if (card.rating == null)
                          Text(
                            l.homeNewCook,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          )
                        else
                          Semantics(
                            label: l.homeRatingLabel(
                              formatNumber(l, card.rating!),
                              card.ratingCount,
                            ),
                            child: ExcludeSemantics(
                              child: Text(
                                l.homeRating(
                                  formatNumber(l, card.rating!),
                                  card.ratingCount,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ExcludeSemantics(child: Text('•', style: muted)),
                        Text(distanceText(l, card.distanceKm), style: muted),
                      ],
                    ),
                    if (tags.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(tags, style: muted),
                    ],
                    const SizedBox(height: 6),
                    _Pill(
                      text: l.homeCapacity(v.dailyCapacity),
                      background: AppColors.surfaceLow,
                      foreground: AppColors.herb,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One dish in the "For You" row.
class ForYouCard extends StatelessWidget {
  const ForYouCard({super.key, required this.item, required this.onTap});
  final ForYouItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SizedBox(
      width: 220,
      child: Material(
        color: Colors.white,
        borderRadius: _cardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  _Thumb(
                    url: item.dish.photoUrl,
                    width: 220,
                    height: 130,
                    icon: Icons.restaurant,
                  ),
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        priceText(l, item.dish.price),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dishTitle(l, item.dish),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item.kitchenName != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.restaurant,
                            size: 14,
                            color: AppColors.herb,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              item.kitchenName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (item.reason.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _Pill(
                        text: item.reason,
                        icon: Icons.eco_outlined,
                        background: AppColors.surfaceLow,
                        foreground: AppColors.herb,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "For You" with nothing cached yet.
class ForYouEmpty extends StatelessWidget {
  const ForYouEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      key: const Key('home-for-you-empty'),
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: _cardRadius,
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.surface,
            child: Icon(Icons.auto_awesome_outlined, color: AppColors.saffron),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.homeForYouEmptyTitle,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  l.homeForYouEmptyBody,
                  style: const TextStyle(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Grey placeholder blocks while cooks load.
class HomeLoadingSkeleton extends StatelessWidget {
  const HomeLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget bar(double widthFactor) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        height: 12,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
    return Semantics(
      key: const Key('home-loading'),
      label: l.homeLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: _cardRadius,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          bar(0.9),
                          const SizedBox(height: 10),
                          bar(0.6),
                          const SizedBox(height: 10),
                          bar(0.4),
                        ],
                      ),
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

/// No cooks within the distance / filters.
class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({
    super.key,
    required this.filtered,
    required this.onWiden,
    required this.onClearFilters,
  });

  /// Other filters (diet, allergens, price, rating) are narrowing the list.
  final bool filtered;
  final VoidCallback? onWiden;
  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      key: const Key('home-empty'),
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: _cardRadius,
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.surface,
            child: Icon(Icons.storefront_outlined, color: AppColors.herb),
          ),
          const SizedBox(height: 12),
          Text(
            l.homeEmptyTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            filtered ? l.homeEmptyFilteredBody : l.homeEmptyBody,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
          if (onWiden != null) ...[
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('home-widen'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(160, 48),
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.primary,
              ),
              onPressed: onWiden,
              child: Text(l.homeWidenDistance),
            ),
          ],
          if (onClearFilters != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onClearFilters,
              child: Text(l.homeClearFilters),
            ),
          ],
        ],
      ),
    );
  }
}

/// Loading failed and there is nothing cached to show.
class HomeErrorState extends StatelessWidget {
  const HomeErrorState({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      key: const Key('home-error'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorContainer.withValues(alpha: 0.5),
        borderRadius: _cardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.errorContainer,
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.homeErrorTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.homeErrorBody,
                      style: const TextStyle(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: OutlinedButton(
              key: const Key('home-retry'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(120, 48),
                backgroundColor: Colors.white,
              ),
              onPressed: onRetry,
              child: Text(l.homeRetry),
            ),
          ),
        ],
      ),
    );
  }
}
