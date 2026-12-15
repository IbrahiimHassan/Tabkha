import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/error_text.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/auth_controller.dart';
import '../../auth/registration_validator.dart';
import '../../vendor_onboarding/screens/onboarding_page.dart' show pickPhoto;
import '../profile_photo_storage.dart';

/// Edit name, phone, language and profile photo (IB-8). The email is shown
/// but locked. A picked photo is only uploaded when the user taps Save.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  String? _language; // null until the user touches the toggle
  Uint8List? _newPhoto; // picked, not saved yet
  bool _removePhoto = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthController>();
    final user = auth.session.user!;
    _name = TextEditingController(text: user.name);
    _phone = TextEditingController(text: user.phone);
    _email = TextEditingController(text: auth.email ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final bytes = await pickPhoto(context);
    if (bytes == null || !mounted) return;
    setState(() {
      _newPhoto = bytes;
      _removePhoto = false;
    });
  }

  void _dropPhoto() => setState(() {
    _newPhoto = null;
    _removePhoto = true;
  });

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthController>();
    final settings = context.read<SettingsController>();
    final photos = context.read<ProfilePhotoStorage>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final photo = _newPhoto;
      String? photoUrl;
      if (photo != null) {
        try {
          photoUrl = await photos.upload(auth.session.user!.uid, photo);
        } catch (_) {
          if (mounted) setState(() => _error = l.profilePhotoUploadError);
          return;
        }
      }
      await auth.updateProfile(
        name: _name.text,
        phone: _phone.text,
        language: _language,
        photoUrl: photoUrl,
        clearPhoto: _removePhoto,
      );
      messenger.showSnackBar(SnackBar(content: Text(l.profileSaved)));
      if (router.canPop()) router.pop();
      // Applied last: it rebuilds the whole app in the new language.
      if (_language != null) await settings.setLanguage(_language!);
    } catch (_) {
      if (mounted) setState(() => _error = l.profileSaveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final user = context.watch<AuthController>().session.user;
    final isArabic = (_language ?? Localizations.localeOf(context).languageCode) == 'ar';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: context.canPop() ? const BackButton() : null,
        title: Text(l.editProfileTitle, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: GestureDetector(
                    key: const Key('edit-photo'),
                    onTap: _saving ? null : _changePhoto,
                    child: Stack(
                      alignment: AlignmentDirectional.bottomEnd,
                      children: [
                        UserAvatar(
                          key: const Key('edit-avatar'),
                          name: user?.name ?? '',
                          photoUrl: _removePhoto ? null : user?.photoUrl,
                          bytes: _newPhoto,
                          radius: 44,
                        ),
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.primary,
                          child: Icon(Icons.photo_camera_outlined, size: 16, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_newPhoto != null || (!_removePhoto && user?.photoUrl != null))
                  Center(
                    child: TextButton(
                      key: const Key('edit-photo-remove'),
                      onPressed: _saving ? null : _dropPhoto,
                      child: Text(l.photoRemove),
                    ),
                  ),
                FieldLabel(l.fullName),
                TextFormField(
                  key: const Key('edit-name'),
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      validationMessage(l, RegistrationValidator.name(v)),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.person_outline,
                      color: AppColors.outline,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: FieldLabel(l.emailLabel)),
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: AppColors.outline,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l.profileEmailProtected,
                      style: t.labelSmall?.copyWith(color: AppColors.outline),
                    ),
                  ],
                ),
                AppTextField(
                  key: const Key('edit-email'),
                  controller: _email,
                  icon: Icons.mail_outline,
                  readOnly: true,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(l.profileEmailNote, style: t.bodySmall?.copyWith(color: AppColors.onSurfaceVariant)),
                ),
                FieldLabel(l.phoneNumber),
                TextFormField(
                  key: const Key('edit-phone'),
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  validator: (v) =>
                      validationMessage(l, RegistrationValidator.phone(v)),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      Icons.phone_outlined,
                      color: AppColors.outline,
                    ),
                  ),
                ),
                FieldLabel(l.languageLabel),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: LanguageToggle(
                    isArabic: isArabic,
                    arabicLabel: l.languageArabic,
                    englishLabel: l.languageEnglish,
                    onChanged: (code) => setState(() => _language = code),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  MessageBanner(text: _error!),
                ],
                const SizedBox(height: 24),
                LoadingButton(
                  key: const Key('edit-save'),
                  label: l.profileSave,
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
