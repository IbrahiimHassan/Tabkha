import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../vendor_onboarding/screens/onboarding_page.dart' show pickPhoto;
import '../listing_service.dart';
import '../snap_speak_controller.dart';

String listingErrorText(AppLocalizations l, String key) {
  switch (key) {
    case 'dailyLimit':
      return l.snapErrorDaily;
    case 'notVerified':
      return l.snapErrorNotVerified;
    case 'publishFailed':
      return l.snapErrorPublish;
    default:
      return l.snapErrorGenerate;
  }
}

/// Snap & Speak step 1 (IB-11): photo, voice note (or typed words), generate.
class SnapSpeakScreen extends StatefulWidget {
  const SnapSpeakScreen({super.key});

  @override
  State<SnapSpeakScreen> createState() => _SnapSpeakScreenState();
}

class _SnapSpeakScreenState extends State<SnapSpeakScreen> {
  late final TextEditingController _text;
  bool _showErrors = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: context.read<SnapSpeakController>().text);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final c = context.read<SnapSpeakController>();
    final bytes = await pickPhoto(context);
    if (bytes != null) c.setPhoto(bytes);
  }

  Future<void> _generate() async {
    final c = context.read<SnapSpeakController>();
    final l = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _showErrors = true;
      _error = null;
    });
    if (c.photo == null || !(c.voice != null || c.text.trim().isNotEmpty)) return;
    try {
      await c.generate();
      if (mounted && c.hasDraft) router.pushNamed(AppRoutes.snapReview);
    } on ListingException catch (e) {
      if (mounted) setState(() => _error = listingErrorText(l, e.key));
    } catch (_) {
      if (mounted) setState(() => _error = l.snapErrorGenerate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final c = context.watch<SnapSpeakController>();
    final noPhoto = _showErrors && c.photo == null;
    final noInput = _showErrors && c.photo != null && c.voice == null && c.text.trim().isEmpty;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: context.canPop() ? const BackButton() : null,
        title: Text(l.snapSpeakTitle, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.snapSpeakIntro, style: t.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant)),
                    if (c.restored && c.photo != null) _ResumeCard(controller: c),
                    FieldLabel(l.snapPhotoLabel),
                    _PhotoBox(controller: c, error: noPhoto, onPick: _pickPhoto),
                    if (noPhoto)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(l.snapNeedPhoto,
                            key: const Key('snap-photo-error'),
                            style: t.bodySmall?.copyWith(color: AppColors.error)),
                      ),
                    FieldLabel(l.voiceLabel),
                    _VoiceBox(controller: c),
                    FieldLabel(l.voiceOrType),
                    TextField(
                      key: const Key('snap-text'),
                      controller: _text,
                      maxLines: 3,
                      maxLength: 500,
                      onChanged: c.setText,
                      decoration: InputDecoration(hintText: l.voiceTypeHint),
                    ),
                    if (noInput)
                      Text(l.snapNeedVoiceOrText,
                          key: const Key('snap-input-error'),
                          style: t.bodySmall?.copyWith(color: AppColors.error)),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      MessageBanner(text: _error!),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (c.generating)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(l.snapGenerating,
                          key: const Key('snap-generating'),
                          textAlign: TextAlign.center,
                          style: t.bodyMedium?.copyWith(color: AppColors.primary)),
                    ),
                  LoadingButton(
                    key: const Key('snap-generate'),
                    label: l.snapGenerate,
                    icon: Icons.auto_awesome,
                    loading: c.generating,
                    onPressed: _generate,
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

/// Shown when an unfinished listing was restored from local storage.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.controller});
  final SnapSpeakController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: AppColors.mint.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.draftResumeTitle,
                key: const Key('draft-restored'),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                if (controller.hasDraft)
                  FilledButton(
                    key: const Key('draft-resume'),
                    onPressed: () => context.pushNamed(AppRoutes.snapReview),
                    child: Text(l.draftResume),
                  ),
                TextButton(
                  key: const Key('draft-discard'),
                  onPressed: () => controller.discard(),
                  child: Text(l.draftDiscard),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoBox extends StatelessWidget {
  const _PhotoBox({required this.controller, required this.error, required this.onPick});
  final SnapSpeakController controller;
  final bool error;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final photo = controller.photo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1.5,
          child: Material(
            color: AppColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: error ? AppColors.error : AppColors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: photo == null
                ? InkWell(
                    key: const Key('snap-photo-add'),
                    onTap: onPick,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          size: 44,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(l.snapPhotoAdd, style: t.titleMedium),
                      ],
                    ),
                  )
                : Image.memory(photo, key: const Key('snap-photo-preview'), fit: BoxFit.cover),
          ),
        ),
        if (photo != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(spacing: 8, children: [
              TextButton.icon(
                key: const Key('snap-photo-replace'),
                onPressed: onPick,
                icon: const Icon(Icons.autorenew),
                label: Text(l.photoReplace),
              ),
              TextButton.icon(
                key: const Key('snap-photo-remove'),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: () => controller.setPhoto(null),
                icon: const Icon(Icons.delete_outline),
                label: Text(l.photoRemove),
              ),
            ]),
          ),
      ],
    );
  }
}

class _VoiceBox extends StatelessWidget {
  const _VoiceBox({required this.controller});
  final SnapSpeakController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final c = controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.recording)
          FilledButton.icon(
            key: const Key('voice-stop'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: c.stopRecording,
            icon: const Icon(Icons.stop_circle_outlined),
            label: Text(l.voiceStop),
          )
        else
          OutlinedButton.icon(
            key: const Key('voice-record'),
            onPressed: c.generating ? null : c.startRecording,
            icon: const Icon(Icons.mic_none),
            label: Text(c.voice == null ? l.voiceRecord : l.voiceRerecord),
          ),
        if (c.recording)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l.voiceRecording,
                key: const Key('voice-recording'), style: t.bodySmall?.copyWith(color: AppColors.error)),
          ),
        if (c.voice != null && !c.recording)
          Row(
            children: [
              Icon(Icons.check_circle, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.voiceRecorded,
                  key: const Key('voice-recorded'),
                  style: t.bodyMedium?.copyWith(color: AppColors.primary),
                ),
              ),
              TextButton(
                key: const Key('voice-remove'),
                onPressed: c.removeVoice,
                child: Text(l.photoRemove),
              ),
            ],
          ),
        if (c.micDenied)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: MessageBanner(text: l.voiceMicDenied, isError: false),
          ),
      ],
    );
  }
}
