import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/auth_controller.dart';
import '../../discovery/widgets/shared_widgets.dart' show PhotoThumb;
import '../../orders/widgets/stitch_business_widgets.dart';

/// Title in the current language, falling back to the other one.
String dishTitle(Dish d, bool isArabic) {
  final primary = isArabic ? d.titleAr : d.titleEn;
  return primary.trim().isNotEmpty ? primary : (isArabic ? d.titleEn : d.titleAr);
}

String formatPrice(double p) => p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(2);

/// The cook's own menu (IB-5): every dish, availability toggle, tap to edit.
class MyDishesScreen extends StatefulWidget {
  const MyDishesScreen({super.key});

  @override
  State<MyDishesScreen> createState() => _MyDishesScreenState();
}

class _MyDishesScreenState extends State<MyDishesScreen> {
  late Stream<List<Dish>> _dishes;
  final _pending = <String>{}; // dish ids with a toggle in flight

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final uid = context.read<AuthController>().session.user!.uid;
    _dishes = context.read<DishRepository>().watchByVendor(uid);
  }

  Future<void> _toggle(Dish d, bool value) async {
    final l = AppLocalizations.of(context);
    final repo = context.read<DishRepository>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _pending.add(d.id));
    try {
      await repo.update(d.copyWith(isAvailable: value));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.dishToggleError)));
    } finally {
      if (mounted) setState(() => _pending.remove(d.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      bottomNavigationBar: const StitchBusinessNavigation(
        selected: AppRoutes.myDishes,
      ),
      appBar: StitchBusinessHeader(
        title: l.myDishesTitle,
        subtitle: context.watch<AuthController>().session.vendor?.kitchenName,
        icon: Icons.restaurant_outlined,
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add-dish'),
        onPressed: () => context.pushNamed(AppRoutes.snapCapture),
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(l.addDish),
      ),
      body: StreamBuilder<List<Dish>>(
        stream: _dishes,
        builder: (context, snap) {
          if (snap.hasError) {
            return _Message(
              icon: Icons.error_outline,
              title: l.dishesLoadError,
              action: TextButton(
                key: const Key('dishes-retry'),
                onPressed: () => setState(_subscribe),
                child: Text(l.cartRetry),
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final dishes = [...snap.data!]
            ..sort((a, b) => dishTitle(a, isArabic).toLowerCase().compareTo(dishTitle(b, isArabic).toLowerCase()));
          if (dishes.isEmpty) {
            return _Message(icon: Icons.restaurant_menu, title: l.dishesEmptyTitle, body: l.dishesEmptyBody);
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: dishes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final d = dishes[i];
              return _DishCard(
                dish: d,
                title: dishTitle(d, isArabic),
                busy: _pending.contains(d.id),
                onToggle: (v) => _toggle(d, v),
                onEdit: () => context.pushNamed(AppRoutes.editDish, pathParameters: {'dishId': d.id}),
              );
            },
          );
        },
      ),
    );
  }
}

class _DishCard extends StatelessWidget {
  const _DishCard({
    required this.dish,
    required this.title,
    required this.busy,
    required this.onToggle,
    required this.onEdit,
  });
  final Dish dish;
  final String title;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final on = dish.isAvailable;
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('dish-card-${dish.id}'),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: PhotoThumb(
                  key: Key('dish-photo-${dish.id}'),
                  url: dish.photoUrl,
                  width: 64,
                  height: 64,
                  icon: Icons.restaurant,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatPrice(dish.price)} ${l.cartCurrency}',
                      style: t.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      on ? l.dishAvailable : l.dishHidden,
                      key: Key('dish-status-${dish.id}'),
                      style: t.labelMedium?.copyWith(
                        color: on ? AppColors.primary : AppColors.outline,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('dish-edit-photo-${dish.id}'),
                tooltip: l.dishChangePhoto,
                onPressed: onEdit,
                icon: const Icon(Icons.photo_camera_outlined),
              ),
              Switch(
                key: Key('dish-switch-${dish.id}'),
                value: on,
                activeTrackColor: AppColors.primary,
                onChanged: busy ? null : onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, this.body, this.action});
  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: AppColors.outline),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          if (body != null) ...[
            const SizedBox(height: 8),
            Text(body!, textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant)),
          ],
          ?action,
        ]),
      ),
    );
  }
}
