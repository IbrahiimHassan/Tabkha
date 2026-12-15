import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Card corner radius shared by Customer Home and Cook Profile.
const kCardRadius = BorderRadius.all(Radius.circular(16));

/// Photo from a web link or a bundled `assets/...` path, or a tinted icon
/// placeholder when missing or broken. (Some sample dishes store an asset path.)
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({
    super.key,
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
          : url!.startsWith('assets/')
          ? Image.asset(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            )
          : Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// Small rounded label, e.g. "Verified" or a capacity note.
class InfoPill extends StatelessWidget {
  const InfoPill({
    super.key,
    required this.text,
    this.icon,
    this.background,
    this.foreground,
  });
  final String text;
  final IconData? icon;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: (background ?? AppColors.mint),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: (foreground ?? AppColors.primary)),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            text,
            style: TextStyle(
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
