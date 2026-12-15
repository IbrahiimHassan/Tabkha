import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A user's profile picture, or their initials when there is none.
///
/// [bytes] (a photo just picked, not saved yet) wins over [photoUrl]. Only
/// real web addresses are loaded, and a photo that fails to load falls back to
/// the initials, so a broken link never shows an error.
class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.bytes,
    this.radius = 52,
  });

  final String name;
  final String? photoUrl;
  final Uint8List? bytes;
  final double radius;

  /// First letters of the first two words of [name].
  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return parts
        .take(2)
        .map((p) => String.fromCharCode(p.runes.first))
        .join()
        .toUpperCase();
  }

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  String? _failedUrl;

  ImageProvider? get _image {
    if (widget.bytes != null) return MemoryImage(widget.bytes!);
    final url = widget.photoUrl;
    if (url == null || url == _failedUrl) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return NetworkImage(url);
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: const Color(0xFFF7E8CF),
      backgroundImage: image,
      onBackgroundImageError: image is NetworkImage
          ? (_, _) {
              if (mounted) setState(() => _failedUrl = widget.photoUrl);
            }
          : null,
      child: image != null
          ? null
          : Text(
              UserAvatar.initialsOf(widget.name),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.herb,
                fontWeight: FontWeight.w700,
                fontSize: widget.radius * 0.7,
              ),
            ),
    );
  }
}
