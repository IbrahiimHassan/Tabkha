import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/dishes/dish_repository.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/error_text.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../auth/auth_controller.dart';
import '../../discovery/widgets/shared_widgets.dart' show PhotoThumb;
import '../../profile/profile_photo_storage.dart';
import '../../vendor_onboarding/screens/onboarding_page.dart' show pickPhoto;
import '../dish_validator.dart';
import 'my_dishes_screen.dart' show formatPrice;

/// Edit an existing dish listing (IB-5). Only the owner can open it; the dish
/// id, owner and verification copy are never changed.
class EditDishScreen extends StatefulWidget {
  const EditDishScreen({super.key, required this.dishId});
  final String dishId;

  @override
  State<EditDishScreen> createState() => _EditDishScreenState();
}

class _EditDishScreenState extends State<EditDishScreen> {
  final _form = GlobalKey<FormState>();
  final _titleEn = TextEditingController();
  final _titleAr = TextEditingController();
  final _descEn = TextEditingController();
  final _descAr = TextEditingController();
  final _price = TextEditingController();
  final _servings = TextEditingController();

  late final Future<Dish?> _load;
  Dish? _dish;
  bool _available = true;
  bool _saving = false;
  Uint8List? _newPhoto; // picked, uploaded when the cook taps Save
  String? _error;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthController>().session.user!.uid;
    _load = context.read<DishRepository>().get(widget.dishId).then((d) {
      // A cook can only edit their own dishes.
      if (d == null || d.vendorId != uid) return null;
      _dish = d;
      _titleEn.text = d.titleEn;
      _titleAr.text = d.titleAr;
      _descEn.text = d.descEn;
      _descAr.text = d.descAr;
      _price.text = formatPrice(d.price);
      _servings.text = '${d.servings}';
      _available = d.isAvailable;
      return d;
    });
  }

  @override
  void dispose() {
    for (final c in [_titleEn, _titleAr, _descEn, _descAr, _price, _servings]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _changePhoto() async {
    final bytes = await pickPhoto(context);
    if (bytes == null || !mounted) return;
    setState(() => _newPhoto = bytes);
  }

  Future<void> _save() async {
    final nameKey = DishValidator.names(_titleEn.text, _titleAr.text);
    setState(() => _nameError = validationMessage(AppLocalizations.of(context), nameKey));
    if (_saving || !_form.currentState!.validate() || nameKey != null) return;
    final l = AppLocalizations.of(context);
    final repo = context.read<DishRepository>();
    final photos = context.read<ProfilePhotoStorage>();
    final uid = context.read<AuthController>().session.user!.uid;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final photo = _newPhoto;
      final photoUrl = photo == null
          ? null
          : await photos.uploadDishPhoto(uid, photo);
      await repo.update(
        _dish!.copyWith(
          photoUrl: photoUrl,
          titleEn: _titleEn.text.trim(),
          titleAr: _titleAr.text.trim(),
          descEn: _descEn.text.trim(),
          descAr: _descAr.text.trim(),
          price: double.parse(_price.text.trim()),
          servings: int.parse(_servings.text.trim()),
          isAvailable: _available,
        ),
      );
      messenger.showSnackBar(SnackBar(content: Text(l.dishSaved)));
      if (router.canPop()) router.pop();
    } catch (_) {
      if (mounted) setState(() => _error = l.dishSaveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: context.canPop() ? const BackButton() : null,
        title: Text(l.editDishTitle, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
      body: FutureBuilder<Dish?>(
        future: _load,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l.dishNotFound, key: const Key('dish-not-found'), textAlign: TextAlign.center),
              ),
            );
          }
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DishPhotoPicker(
                      photoUrl: _dish!.photoUrl,
                      bytes: _newPhoto,
                      enabled: !_saving,
                      onTap: _changePhoto,
                    ),
                    FieldLabel(l.dishNameEn),
                    TextFormField(
                      key: const Key('dish-title-en'),
                      controller: _titleEn,
                    ),
                    FieldLabel(l.dishNameAr),
                    TextFormField(
                      key: const Key('dish-title-ar'),
                      controller: _titleAr,
                      textDirection: TextDirection.rtl,
                    ),
                    if (_nameError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _nameError!,
                          key: const Key('dish-name-error'),
                          style: t.bodySmall?.copyWith(color: AppColors.error)),
                    ),
                  FieldLabel(l.dishDescEn),
                  TextFormField(key: const Key('dish-desc-en'), controller: _descEn, maxLines: 3),
                  FieldLabel(l.dishDescAr),
                  TextFormField(
                    key: const Key('dish-desc-ar'),
                    controller: _descAr,
                    maxLines: 3,
                    textDirection: TextDirection.rtl,
                  ),
                  FieldLabel(l.dishPrice),
                  TextFormField(
                    key: const Key('dish-price'),
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => validationMessage(l, DishValidator.price(v)),
                  ),
                  FieldLabel(l.dishServings),
                  TextFormField(
                    key: const Key('dish-servings'),
                    controller: _servings,
                    keyboardType: TextInputType.number,
                    validator: (v) => validationMessage(l, DishValidator.servings(v)),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    key: const Key('dish-available'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.dishAvailability, style: t.titleMedium),
                    subtitle: Text(l.dishAvailabilitySub),
                    value: _available,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) => setState(() => _available = v),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    MessageBanner(text: _error!),
                  ],
                  const SizedBox(height: 16),
                  LoadingButton(
                    key: const Key('dish-save'),
                    label: l.dishSave,
                    loading: _saving,
                    onPressed: _save,
                  ),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The dish photo with a "Change photo" button; a newly picked photo shows
/// straight away and is only uploaded when the cook saves.
class _DishPhotoPicker extends StatelessWidget {
  const _DishPhotoPicker({
    required this.photoUrl,
    required this.bytes,
    required this.enabled,
    required this.onTap,
  });
  final String? photoUrl;
  final Uint8List? bytes;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: bytes != null
                ? Image.memory(
                    bytes!,
                    key: const Key('dish-photo-new'),
                    fit: BoxFit.cover,
                  )
                : LayoutBuilder(
                    builder: (context, c) => PhotoThumb(
                      key: const Key('dish-photo'),
                      url: photoUrl,
                      width: c.maxWidth,
                      height: c.maxHeight,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('dish-photo-change'),
          onPressed: enabled ? onTap : null,
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(l.dishChangePhoto),
        ),
      ],
    );
  }
}
