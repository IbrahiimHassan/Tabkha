import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import 'cook_order_widgets.dart' show orderMoney;

/// Historical names, prices and quantities remain the order's snapshots. Only
/// the current public dish image is looked up as a visual aid.
class CookOrderItemList extends StatelessWidget {
  const CookOrderItemList({
    super.key,
    required this.items,
    this.showPhotos = false,
  });
  final List<OrderItem> items;
  final bool showPhotos;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final item in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showPhotos) ...[
                CookDishThumbnail(dishId: item.dishId),
                const SizedBox(width: 12),
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '${item.quantity}×',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                flex: 3,
                child: Text(
                  showPhotos ? '${item.quantity}× ${item.name}' : item.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Text(
                  orderMoney(context, item.price * item.quantity),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class CookDishThumbnail extends StatefulWidget {
  const CookDishThumbnail({super.key, required this.dishId});
  final String dishId;
  @override
  State<CookDishThumbnail> createState() => _CookDishThumbnailState();
}

class _CookDishThumbnailState extends State<CookDishThumbnail> {
  late final Future<Dish?> _dish = _load();
  Future<Dish?> _load() async {
    try {
      return await context.read<DishRepository?>()?.get(widget.dishId);
    } catch (_) {
      return null;
    }
  }

  Widget _fallback() => const ColoredBox(
    color: AppColors.surfaceLow,
    child: Center(
      child: Icon(
        Icons.restaurant_outlined,
        color: AppColors.primary,
        size: 23,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      width: 50,
      height: 50,
      child: FutureBuilder<Dish?>(
        future: _dish,
        builder: (context, snapshot) {
          final url = snapshot.data?.photoUrl;
          if (url == null || url.isEmpty) {
            return _fallback();
          }
          if (url.startsWith('assets/')) {
            return Image.asset(
              url,
              key: ValueKey('cook-dish-image-${widget.dishId}'),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(),
            );
          }
          final uri = Uri.tryParse(url);
          if (uri == null || !{'http', 'https'}.contains(uri.scheme)) {
            return _fallback();
          }
          return Image.network(
            url,
            key: ValueKey('cook-dish-image-${widget.dishId}'),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallback(),
          );
        },
      ),
    ),
  );
}
