import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../order_contact.dart';
import 'order_tracking_widgets.dart' show TrackingPanel;

/// Opens a link outside the app (phone dialer, WhatsApp).
typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> _openExternally(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Statuses in which the cook has accepted the order and the customer may
/// reach them.
bool contactAvailable(OrderStatus s) => switch (s) {
  OrderStatus.placed || OrderStatus.rejected || OrderStatus.cancelled => false,
  _ => true,
};

/// "Contact the cook": phone number with Call and WhatsApp buttons, shown to
/// the customer once the cook accepts the order, to add notes or ask something.
class CookContactCard extends StatefulWidget {
  const CookContactCard({super.key, required this.order, this.opener});
  final Order order;
  final UrlOpener? opener;

  @override
  State<CookContactCard> createState() => _CookContactCardState();
}

class _CookContactCardState extends State<CookContactCard> {
  CookContact? _contact;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  OrderContactSource? _source() {
    try {
      return context.read<OrderContactSource?>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _load() async {
    final source = _source();
    if (source == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final c = await source.contactFor(widget.order.id);
      if (mounted) setState(() => _contact = c);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Uri uri) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await (widget.opener ?? _openExternally)(uri);
    } catch (_) {}
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(l.cookContactOpenFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_source() == null) return const SizedBox.shrink();
    return TrackingPanel(
      key: const Key('cook-contact-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.support_agent_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.cookContactTitle,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l.cookContactSub,
            style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
              ),
            )
          else if (_failed)
            TextButton.icon(
              key: const Key('cook-contact-retry'),
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: Text(l.cookContactError),
            )
          else if (_contact == null || !_contact!.hasPhone)
            Text(l.cookContactNoPhone, key: const Key('cook-contact-none'))
          else ...[
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                _contact!.phone,
                key: const Key('cook-contact-phone'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: .5),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('cook-contact-call'),
                    onPressed: () => _open(_contact!.callUri),
                    icon: const Icon(Icons.call_outlined),
                    label: Text(l.cookContactCall),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('cook-contact-whatsapp'),
                    onPressed: () => _open(_contact!.whatsappUri),
                    icon: const Icon(Icons.chat_outlined),
                    label: Text(l.cookContactWhatsapp),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
