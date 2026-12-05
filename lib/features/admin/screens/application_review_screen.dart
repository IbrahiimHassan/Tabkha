import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/users/user_repository.dart';
import '../../../core/vendors/vendor_repository.dart';
import '../../discovery/widgets/dish_widgets.dart' show kitchenInitials;
import '../../discovery/widgets/profile_widgets.dart'
    show ProfileCard, ProfileMessage;
import '../../discovery/widgets/shared_widgets.dart';
import '../application_review_controller.dart';
import '../id_photo_source.dart';
import '../verification_writer.dart';
import '../widgets/admin_widgets.dart';

/// AL-2 application review: approve, or reject with a reason.
class ApplicationReviewScreen extends StatefulWidget {
  const ApplicationReviewScreen({super.key, required this.vendorId});
  final String vendorId;

  @override
  State<ApplicationReviewScreen> createState() =>
      _ApplicationReviewScreenState();
}

class _ApplicationReviewScreenState extends State<ApplicationReviewScreen> {
  late final ApplicationReviewController _review = ApplicationReviewController(
    vendorId: widget.vendorId,
    vendors: context.read<VendorRepository>(),
    users: context.read<UserRepository>(),
    idPhotos: context.read<IdPhotoSource>(),
    writer: context.read<VerificationWriter>(),
  )..load();
  final _reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    _reason.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _reason.dispose();
    _review.dispose();
    super.dispose();
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String action,
    required bool destructive,
  }) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            key: const Key('admin-confirm-cancel'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.adminCancel),
          ),
          FilledButton(
            key: const Key('admin-confirm'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(100, 44),
              backgroundColor: destructive
                  ? AppColors.error
                  : AppColors.primary,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _approve() async {
    final l = AppLocalizations.of(context);
    final name = _review.vendor!.kitchenName;
    if (!await _confirm(
      title: l.adminApproveConfirmTitle(name),
      body: l.adminApproveConfirmBody,
      action: l.adminApprove,
      destructive: false,
    )) {
      return;
    }
    _finish(await _review.approve(), approved: true, name: name);
  }

  Future<void> _reject() async {
    final l = AppLocalizations.of(context);
    final name = _review.vendor!.kitchenName;
    final reason = _reason.text.trim();
    if (reason.isEmpty) return;
    if (!await _confirm(
      title: l.adminRejectConfirmTitle(name),
      body: '${l.adminRejectConfirmBody}\n\n“$reason”',
      action: l.adminReject,
      destructive: true,
    )) {
      return;
    }
    _finish(await _review.reject(reason), approved: false, name: name);
  }

  void _finish(bool saved, {required bool approved, required String name}) {
    if (!mounted) return;
    if (saved) {
      context.pop(ReviewOutcome(kitchenName: name, approved: approved));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).adminActionFailed)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _review,
      builder: (context, _) {
        final r = _review;
        final pending =
            r.status == ReviewStatus.ready &&
            r.vendor!.verificationStatus == VerificationStatus.pending;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            toolbarHeight: 64,
            titleSpacing: 0,
            title: Text(
              l.adminReviewTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: IconButton(
                  tooltip: l.profileTooltip,
                  onPressed: () => context.pushNamed(AppRoutes.profile),
                  icon: const CircleAvatar(
                    radius: 17,
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      Icons.person_outline,
                      size: 21,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: switch (r.status) {
            ReviewStatus.loading => Semantics(
              key: const Key('admin-review-loading'),
              label: l.adminLoading,
              liveRegion: true,
              child: const Center(child: CircularProgressIndicator()),
            ),
            ReviewStatus.notFound => _centered(
              ProfileMessage(
                key: const Key('admin-review-not-found'),
                icon: Icons.search_off,
                title: l.adminNotFoundTitle,
                body: l.adminNotFoundBody,
                action: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(160, 48),
                  ),
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.goNamed(AppRoutes.adminQueue),
                  child: Text(l.adminBackToQueue),
                ),
              ),
            ),
            ReviewStatus.error => _centered(
              ProfileMessage(
                key: const Key('admin-review-error'),
                error: true,
                icon: Icons.warning_amber_rounded,
                title: l.homeErrorTitle,
                body: l.adminReviewError,
                action: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 48),
                    backgroundColor: Colors.white,
                  ),
                  onPressed: r.load,
                  child: Text(l.homeRetry),
                ),
              ),
            ),
            ReviewStatus.ready => _body(context, r, pending),
          },
          bottomNavigationBar: pending ? _actions(context, r) : null,
        );
      },
    );
  }

  Widget _centered(Widget child) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    ),
  );

  Widget _body(
    BuildContext context,
    ApplicationReviewController r,
    bool pending,
  ) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = r.vendor!;
    final u = r.applicant;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: ListView(
          key: const Key('admin-review-list'),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  v.kitchenName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StatusPill(status: v.verificationStatus),
              ],
            ),
            const SizedBox(height: 16),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    icon: Icons.badge_outlined,
                    title: l.adminApplicant,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u?.name ?? l.adminUnknownApplicant,
                              key: const Key('admin-applicant-name'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (u != null && u.phone.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.phone_outlined,
                                    size: 16,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: SelectableText(u.phone),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _ApplicantAvatar(user: u, fallbackName: v.kitchenName),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    icon: Icons.location_on_outlined,
                    title: l.adminKitchenAddress,
                  ),
                  Text(v.address.trim().isEmpty ? '—' : v.address.trim()),
                  if (v.bio.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    SectionTitle(
                      icon: Icons.favorite_border,
                      title: l.cookAboutBio,
                    ),
                    Text(v.bio.trim()),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    icon: Icons.contact_mail_outlined,
                    title: l.adminIdTitle,
                  ),
                  _IdPhoto(review: r),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    icon: Icons.photo_library_outlined,
                    title: v.kitchenPhotoUrls.isEmpty
                        ? l.adminKitchenPhotos
                        : l.cookTabWithCount(
                            l.adminKitchenPhotos,
                            v.kitchenPhotoUrls.length,
                          ),
                  ),
                  if (v.kitchenPhotoUrls.isEmpty)
                    Text(
                      l.adminNoKitchenPhotos,
                      style: const TextStyle(color: AppColors.onSurfaceVariant),
                    )
                  else
                    SingleChildScrollView(
                      key: const Key('admin-kitchen-photos'),
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final url in v.kitchenPhotoUrls)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: PhotoThumb(
                                  url: url,
                                  width: 160,
                                  height: 120,
                                  icon: Icons.kitchen_outlined,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ProfileCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    icon: Icons.clean_hands_outlined,
                    title: l.adminPledgeTitle,
                  ),
                  Row(
                    key: Key(
                      v.hygienePledge
                          ? 'admin-pledge-signed'
                          : 'admin-pledge-missing',
                    ),
                    children: [
                      Icon(
                        v.hygienePledge
                            ? Icons.check_circle
                            : Icons.cancel_outlined,
                        color: v.hygienePledge
                            ? AppColors.herb
                            : AppColors.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          v.hygienePledge
                              ? l.adminPledgeSigned
                              : l.adminPledgeMissing,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (v.verificationStatus == VerificationStatus.rejected &&
                (v.rejectionReason ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              ProfileCard(
                key: const Key('admin-rejection-reason'),
                color: AppColors.errorContainer.withValues(alpha: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionTitle(
                      icon: Icons.report_outlined,
                      title: l.adminRejectionReason,
                    ),
                    Text(v.rejectionReason!.trim()),
                  ],
                ),
              ),
            ],
            if (pending) ...[
              const SizedBox(height: 12),
              ProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.adminReasonLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('admin-reason'),
                      controller: _reason,
                      enabled: !r.saving,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: l.adminReasonHint,
                        fillColor: AppColors.surfaceLow,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _actions(BuildContext context, ApplicationReviewController r) {
    final l = AppLocalizations.of(context);
    final canReject = r.canDecide && _reason.text.trim().isNotEmpty;
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('admin-reject'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  foregroundColor: AppColors.error,
                  backgroundColor: AppColors.errorContainer.withValues(
                    alpha: 0.6,
                  ),
                  side: BorderSide.none,
                ),
                onPressed: canReject ? _reject : null,
                icon: const Icon(Icons.close),
                label: Text(
                  l.adminReject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                key: const Key('admin-approve'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed: r.canDecide ? _approve : null,
                icon: r.saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  l.adminApprove,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApplicantAvatar extends StatelessWidget {
  const _ApplicantAvatar({required this.user, required this.fallbackName});
  final AppUser? user;
  final String fallbackName;

  @override
  Widget build(BuildContext context) {
    final url = user?.photoUrl;
    final initials = Text(
      kitchenInitials(user?.name ?? fallbackName),
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
    );
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.primary,
        child: url == null || url.isEmpty
            ? initials
            : ClipOval(
                child: Image.network(
                  url,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(child: initials),
                ),
              ),
      ),
    );
  }
}

/// The national ID: blurred until tapped; a placeholder when missing or
/// unloadable (never an error).
class _IdPhoto extends StatelessWidget {
  const _IdPhoto({required this.review});
  final ApplicationReviewController review;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget placeholder(Key key, IconData icon, String title, [String? body]) =>
        Container(
          key: key,
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.outline),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (body != null)
                      Text(
                        body,
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );

    switch (review.idState) {
      case IdPhotoState.none:
        return placeholder(
          const Key('admin-id-none'),
          Icons.no_photography_outlined,
          l.adminIdNone,
        );
      case IdPhotoState.unavailable:
        return placeholder(
          const Key('admin-id-unavailable'),
          Icons.image_not_supported_outlined,
          l.adminIdUnavailable,
          l.adminIdUnavailableBody,
        );
      case IdPhotoState.loading:
        return Container(
          height: 180,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const CircularProgressIndicator(),
        );
      case IdPhotoState.loaded:
        final revealed = review.idRevealed;
        final image = Image.memory(
          review.idBytes!,
          key: const Key('admin-id-image'),
          height: 180,
          width: double.infinity,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => placeholder(
            const Key('admin-id-unavailable'),
            Icons.image_not_supported_outlined,
            l.adminIdUnavailable,
            l.adminIdUnavailableBody,
          ),
        );
        return Semantics(
          button: true,
          label: revealed ? l.adminIdHide : l.adminIdTapToReveal,
          child: GestureDetector(
            key: const Key('admin-id-reveal'),
            onTap: review.toggleId,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (revealed)
                    image
                  else
                    ImageFiltered(
                      key: const Key('admin-id-blurred'),
                      imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: image,
                    ),
                  if (!revealed)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.lock_outline,
                              color: AppColors.saffron,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.adminIdPrivate,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    l.adminIdTapToReveal,
                                    style: const TextStyle(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.visibility_outlined),
                          ],
                        ),
                      ),
                    )
                  else
                    PositionedDirectional(
                      top: 8,
                      end: 8,
                      child: CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(
                          Icons.visibility_off_outlined,
                          color: AppColors.onSurface,
                          semanticLabel: l.adminIdHide,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
    }
  }
}
