import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../photo_picker.dart';

/// Shared layout of the three onboarding steps: step label, progress bar,
/// scrollable body and a bottom action area.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.actions,
    this.onBack,
  });

  final int step; // 1..3
  final String title;
  final String subtitle;
  final List<Widget> children;
  final List<Widget> actions;
  final VoidCallback? onBack;

  static const totalSteps = 3;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: onBack == null
            ? null
            : IconButton(
                key: const Key('onboarding-back'),
                tooltip: l.onboardingBack,
                icon: const BackButtonIcon(),
                onPressed: onBack,
              ),
        title: Text(
          l.onboardingStepOf(step, totalSteps),
          key: const Key('onboarding-step-label'),
          style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        actions: [
          // Settings holds log out, so a cook is never trapped in onboarding.
          IconButton(
            key: const Key('onboarding-settings'),
            tooltip: l.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.pushNamed(AppRoutes.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  key: const Key('onboarding-progress'),
                  value: step / totalSteps,
                  minHeight: 8,
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: t.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: t.bodyMedium?.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...children,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: actions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet asking where a photo comes from.
Future<PhotoSource?> showPhotoSourceSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showModalBottomSheet<PhotoSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('source-camera'),
            leading: const Icon(
              Icons.photo_camera_outlined,
              color: AppColors.primary,
            ),
            title: Text(l.photoTake),
            onTap: () => Navigator.pop(ctx, PhotoSource.camera),
          ),
          ListTile(
            key: const Key('source-gallery'),
            leading: const Icon(
              Icons.photo_library_outlined,
              color: AppColors.primary,
            ),
            title: Text(l.photoChoose),
            onTap: () => Navigator.pop(ctx, PhotoSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Asks for a source, then picks. Returns null if cancelled; shows a message
/// if the camera or gallery could not be opened.
Future<Uint8List?> pickPhoto(BuildContext context) async {
  final source = await showPhotoSourceSheet(context);
  if (source == null || !context.mounted) return null;
  final picker = context.read<PhotoPicker>();
  final messenger = ScaffoldMessenger.of(context);
  final l = AppLocalizations.of(context);
  try {
    return await picker.pick(source);
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l.photoPickError)));
    return null;
  }
}
