import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../orders/widgets/stitch_business_widgets.dart';

class PremiumHeader extends StatelessWidget implements PreferredSizeWidget {
  const PremiumHeader({super.key, required this.title});
  final String title;
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) => StitchBusinessHeader(
    title: title,
    toolbarHeight: 64,
    titleSize: 18,
    onBack: () {
      final router = GoRouter.maybeOf(context);
      if (router?.canPop() == true) {
        router!.pop();
      } else {
        router?.goNamed(AppRoutes.cookDashboard);
      }
    },
  );
}

class PremiumPanel extends StatelessWidget {
  const PremiumPanel({
    super.key,
    required this.child,
    this.color,
    this.padding = 16,
  });
  final Widget child;
  final Color? color;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: (color ?? AppColors.card),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: AppColors.outlineVariant.withValues(alpha: .08),
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .025),
          blurRadius: 3,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class PremiumPill extends StatelessWidget {
  const PremiumPill(
    this.text, {
    super.key,
    this.color,
    this.foreground,
    this.icon,
  });
  final String text;
  final Color? color;
  final Color? foreground;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: (color ?? AppColors.surface),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 15, color: (foreground ?? AppColors.primary)),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: (foreground ?? AppColors.primary),
            ),
          ),
        ),
      ],
    ),
  );
}
