import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/error_text.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../dishes/dish_validator.dart';
import '../../dishes/screens/my_dishes_screen.dart' show formatPrice;
import '../listing_draft.dart';
import '../listing_service.dart';
import '../snap_speak_controller.dart';
import 'snap_speak_screen.dart' show listingErrorText;

/// Allergens the AI can suggest and the cook can toggle (same list the
/// Cloud Function accepts).
const kAllergens = ['gluten', 'dairy', 'nuts', 'peanuts', 'eggs', 'fish', 'shellfish', 'soy', 'sesame'];

String allergenLabel(AppLocalizations l, String a) {
  switch (a) {
    case 'gluten':
      return l.allergenGluten;
    case 'dairy':
      return l.allergenDairy;
    case 'nuts':
      return l.allergenNuts;
    case 'peanuts':
      return l.allergenPeanuts;
    case 'eggs':
      return l.allergenEggs;
    case 'fish':
      return l.allergenFish;
    case 'shellfish':
      return l.allergenShellfish;
    case 'soy':
      return l.allergenSoy;
    case 'sesame':
      return l.allergenSesame;
    default:
      return a;
  }
}

/// Snap & Speak step 2 (IB-11): the cook reviews and edits the AI draft, then
/// publishes. Nothing goes live before she taps Publish.
class ReviewListingScreen extends StatefulWidget {
  const ReviewListingScreen({super.key});

  @override
  State<ReviewListingScreen> createState() => _ReviewListingScreenState();
}

class _ReviewListingScreenState extends State<ReviewListingScreen> {
  final _form = GlobalKey<FormState>();
  final _titleEn = TextEditingController();
  final _titleAr = TextEditingController();
  final _descEn = TextEditingController();
  final _descAr = TextEditingController();
  final _price = TextEditingController();
  final _servings = TextEditingController();
  late final Set<String> _allergens;
  late final List<String> _tags;
  String? _nameError;
  String? _error;

  @override
  void initState() {
    super.initState();
    final d = context.read<SnapSpeakController>().draft ?? const ListingDraft();
    _titleEn.text = d.titleEn;
    _titleAr.text = d.titleAr;
    _descEn.text = d.descEn;
    _descAr.text = d.descAr;
    _price.text = d.price > 0 ? formatPrice(d.price) : '';
    _servings.text = '${d.servings}';
    _allergens = {...d.allergens};
    _tags = [...d.tags];
  }

  @override
  void dispose() {
    for (final c in [_titleEn, _titleAr, _descEn, _descAr, _price, _servings]) {
      c.dispose();
    }
    super.dispose();
  }

  ListingDraft _current() => ListingDraft(
    titleEn: _titleEn.text.trim(),
    titleAr: _titleAr.text.trim(),
    descEn: _descEn.text.trim(),
    descAr: _descAr.text.trim(),
    price: double.tryParse(_price.text.trim()) ?? 0,
    servings: int.tryParse(_servings.text.trim()) ?? 1,
    tags: _tags,
    allergens: _allergens.toList(),
  );

  /// Every change is also kept locally, so leaving this screen loses nothing.
  void _changed() => context.read<SnapSpeakController>().updateDraft(_current());

  Future<void> _publish() async {
    final l = AppLocalizations.of(context);
    final nameKey = DishValidator.names(_titleEn.text, _titleAr.text);
    setState(() => _nameError = validationMessage(l, nameKey));
    if (!_form.currentState!.validate() || nameKey != null) return;
    final c = context.read<SnapSpeakController>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _error = null);
    try {
      await c.publish(_current());
      messenger.showSnackBar(SnackBar(content: Text(l.reviewPublished)));
      router.goNamed(AppRoutes.myDishes);
    } on ListingException catch (e) {
      if (mounted) setState(() => _error = listingErrorText(l, e.key));
    } catch (_) {
      if (mounted) setState(() => _error = l.snapErrorPublish);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final c = context.watch<SnapSpeakController>();

    if (!c.hasDraft && !c.publishing) {
      return Scaffold(
        appBar: AppBar(backgroundColor: Colors.transparent, leading: context.canPop() ? const BackButton() : null),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l.reviewNoDraft, key: const Key('review-no-draft'), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.goNamed(AppRoutes.snapCapture),
                child: Text(l.snapSpeakTitle),
              ),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: context.canPop() ? const BackButton() : null,
        title: Text(l.reviewTitle, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Form(
                  key: _form,
                  onChanged: _changed,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    MessageBanner(text: l.reviewAiNote, isError: false),
                    if (c.photo != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 2,
                            child: Image.memory(c.photo!, key: const Key('review-photo'), fit: BoxFit.cover),
                          ),
                        ),
                      ),
                    FieldLabel(l.dishNameEn),
                    TextFormField(key: const Key('dish-title-en'), controller: _titleEn),
                    FieldLabel(l.dishNameAr),
                    TextFormField(key: const Key('dish-title-ar'), controller: _titleAr, textDirection: TextDirection.rtl),
                    if (_nameError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(_nameError!,
                            key: const Key('dish-name-error'),
                            style: t.bodySmall?.copyWith(color: AppColors.error)),
                      ),
                    FieldLabel(l.dishDescEn),
                    TextFormField(key: const Key('dish-desc-en'), controller: _descEn, maxLines: 3),
                    FieldLabel(l.dishDescAr),
                    TextFormField(
                        key: const Key('dish-desc-ar'), controller: _descAr, maxLines: 3, textDirection: TextDirection.rtl),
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
                    FieldLabel(l.allergensLabel),
                    Wrap(spacing: 8, runSpacing: 4, children: [
                      for (final a in kAllergens)
                        FilterChip(
                          key: Key('allergen-$a'),
                          label: Text(allergenLabel(l, a)),
                          selected: _allergens.contains(a),
                          selectedColor: AppColors.mint,
                          onSelected: (on) {
                            setState(() => on ? _allergens.add(a) : _allergens.remove(a));
                            _changed();
                          },
                        ),
                    ]),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      MessageBanner(text: _error!),
                    ],
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: LoadingButton(
                key: const Key('review-publish'),
                label: l.reviewPublish,
                loading: c.publishing,
                onPressed: _publish,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
