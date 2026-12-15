import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import 'home_labels.dart';
import 'shared_widgets.dart';

/// White rounded card used for the profile sections.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: (color ?? AppColors.card),
      borderRadius: kCardRadius,
    ),
    child: child,
  );
}

/// Icon in a tinted circle, title and body: capacity, deadline, delivery.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.trailing,
    this.bodyColor,
  });
  final IconData icon;
  final String title;
  final String body;
  final Widget? trailing;
  final Color? bodyColor;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        radius: 20,
        backgroundColor: AppColors.surface,
        child: Icon(icon, color: AppColors.herb, size: 20),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 2),
            Text(
              body,
              style: TextStyle(
                color: (bodyColor ?? AppColors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// AI review summary, or a neutral placeholder when there is none yet.
class ReviewSummaryCard extends StatelessWidget {
  const ReviewSummaryCard({
    super.key,
    required this.summary,
    required this.ratingCount,
  });
  final String? summary;
  final int ratingCount;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = summary?.trim() ?? '';
    final header = Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
      color: AppColors.surfaceLow,
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Icon(Icons.auto_awesome, color: AppColors.saffron, size: 20),
          Text(
            l.cookSummaryTitle,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (text.isNotEmpty && ratingCount > 0)
            Text(
              l.cookSummaryFrom(ratingCount),
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
            ),
        ],
      ),
    );
    final Widget body;
    if (text.isEmpty) {
      body = Column(
        key: const Key('profile-no-summary'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.cookNoSummaryTitle,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            l.cookNoSummaryBody,
            style: TextStyle(color: AppColors.onSurfaceVariant),
          ),
        ],
      );
    } else {
      body = Column(
        key: const Key('profile-summary'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final line in _lines(text)) line],
      );
    }
    return ClipRRect(
      borderRadius: kCardRadius,
      child: ColoredBox(
        color: AppColors.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Padding(padding: const EdgeInsets.all(16), child: body),
          ],
        ),
      ),
    );
  }

  /// Lines starting with -, * or • become bullets; lines ending with ':' are
  /// headings; anything else is a paragraph.
  static List<Widget> _lines(String text) {
    final out = <Widget>[];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final bullet = RegExp(r'^[-*•]\s*').firstMatch(line);
      if (bullet != null) {
        out.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(child: Text('•  ')),
                Expanded(child: Text(line.substring(bullet.end))),
              ],
            ),
          ),
        );
      } else if (line.endsWith(':')) {
        out.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4, bottom: 4),
            child: Semantics(
              header: true,
              child: Text(
                line.substring(0, line.length - 1),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        );
      } else {
        out.add(
          Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(line)),
        );
      }
    }
    return out;
  }
}

/// One dish on "Today's menu".
class MenuDishCard extends StatelessWidget {
  const MenuDishCard({
    super.key,
    required this.dish,
    required this.closed,
    required this.onTap,
    required this.onAdd,
  });
  final Dish dish;
  final bool closed;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final title = dishTitle(l, dish);
    final desc = l.localeName == 'ar' && dish.descAr.isNotEmpty
        ? dish.descAr
        : dish.descEn;
    return Material(
      color: AppColors.card,
      borderRadius: kCardRadius,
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
                child: PhotoThumb(
                  url: dish.photoUrl,
                  width: 88,
                  height: 88,
                  icon: Icons.restaurant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (dish.tags.isNotEmpty || dish.allergens.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final t in dish.tags)
                            InfoPill(
                              text: tagLabel(l, t),
                              background: AppColors.surfaceLow,
                              foreground: AppColors.onSurfaceVariant,
                            ),
                          for (final a in dish.allergens)
                            Semantics(
                              label: l.cookContains(
                                allergenLabel(l, a.toLowerCase()),
                              ),
                              child: ExcludeSemantics(
                                child: InfoPill(
                                  key: ValueKey(
                                    'allergen-${dish.id}-${a.toLowerCase()}',
                                  ),
                                  text: allergenLabel(l, a.toLowerCase()),
                                  icon: Icons.warning_amber_rounded,
                                  background: const Color(0xFFFFF0D9),
                                  foreground: const Color(0xFF7A4B00),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            priceText(l, dish.price),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton.filled(
                          key: ValueKey('add-${dish.id}'),
                          tooltip: l.cookAddToCart(title),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.surface,
                            minimumSize: const Size(44, 44),
                          ),
                          onPressed: closed ? null : onAdd,
                          icon: const Icon(Icons.add),
                        ),
                      ],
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

/// One customer review.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = (review.customerName ?? '').trim();
    final stars = review.rating.clamp(0, 5);
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                name.isEmpty ? l.cookCustomer : name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Semantics(
                label: l.cookStarsLabel(stars),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 5; i++)
                        Icon(
                          i < stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 16,
                          color: AppColors.saffron,
                        ),
                    ],
                  ),
                ),
              ),
              Text(
                DateFormat.yMMMd(l.localeName).format(review.createdAt),
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (review.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(review.comment.trim()),
          ],
        ],
      ),
    );
  }
}

/// Centered icon, title and body for empty tabs and whole-page states.
class ProfileMessage extends StatelessWidget {
  const ProfileMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.error = false,
  });
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final bool error;

  @override
  Widget build(BuildContext context) => ProfileCard(
    padding: const EdgeInsets.all(20),
    color: error
        ? AppColors.errorContainer.withValues(alpha: 0.5)
        : AppColors.card,
    child: Column(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: error ? AppColors.errorContainer : AppColors.surface,
          child: Icon(icon, color: error ? AppColors.error : AppColors.herb),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.onSurfaceVariant),
        ),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}
