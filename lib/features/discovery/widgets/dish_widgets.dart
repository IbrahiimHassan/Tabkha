import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import 'home_labels.dart';
import 'shared_widgets.dart';

const _allergenBg = Color(0xFFFFF0D9);
const _allergenFg = Color(0xFF7A4B00);

/// "OA" for "Om Ahmed's Kitchen": the first letters of the first two words.
String kitchenInitials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
}

/// The cook behind the dish; tapping opens (or returns to) her profile.
class DishCookCard extends StatelessWidget {
  const DishCookCard({super.key, required this.vendor, required this.onTap});
  final Vendor vendor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      label: l.dishOpenCook(vendor.kitchenName),
      child: Material(
        color: Colors.white,
        borderRadius: kCardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('dish-cook-card'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      kitchenInitials(vendor.kitchenName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vendor.kitchenName,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      InfoPill(
                        text: l.homeVerified,
                        icon: Icons.verified_outlined,
                      ),
                      if (vendor.address.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          vendor.address.trim(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: Icon(
                    rtl ? Icons.chevron_left : Icons.chevron_right,
                    color: AppColors.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Allergen warning with clearly marked chips, or a "none listed" note.
class AllergenNotice extends StatelessWidget {
  const AllergenNotice({super.key, required this.dish});
  final Dish dish;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      key: const Key('dish-allergens'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: kCardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline, color: _allergenFg, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.dishAllergenTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l.dishAllergenBody,
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          if (dish.allergens.isEmpty)
            Text(
              l.dishNoAllergens,
              style: const TextStyle(fontWeight: FontWeight.w600),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in dish.allergens)
                  Semantics(
                    label: l.cookContains(allergenLabel(l, a.toLowerCase())),
                    child: ExcludeSemantics(
                      child: Container(
                        key: ValueKey('dish-allergen-${a.toLowerCase()}'),
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _allergenBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _allergenFg.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 16,
                              color: _allergenFg,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                allergenLabel(l, a.toLowerCase()),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _allergenFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// − n + in a white pill.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });
  final int quantity;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final enabled = onDecrease != null || onIncrease != null;
    return Container(
      decoration: BoxDecoration(
        color: enabled ? Colors.white : AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const Key('dish-qty-minus'),
            tooltip: l.dishDecrease,
            onPressed: onDecrease,
            icon: const Icon(Icons.remove),
          ),
          Semantics(
            label: l.dishQuantity(quantity),
            liveRegion: true,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 24),
                child: Text(
                  '$quantity',
                  key: const Key('dish-qty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: enabled ? AppColors.onSurface : AppColors.outline,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('dish-qty-plus'),
            tooltip: l.dishIncrease,
            onPressed: onIncrease,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
