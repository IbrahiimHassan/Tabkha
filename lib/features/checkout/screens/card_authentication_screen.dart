import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../services/payments/paymob_card_gateway.dart';

/// Bank authentication only. Card entry stays in the native Flutter form.
/// Closing this view always leads to a backend status check, never an order
/// confirmation based on URL parameters or JavaScript messages.
class CardAuthenticationScreen extends StatefulWidget {
  const CardAuthenticationScreen({super.key, required this.challengeUrl});
  final Uri challengeUrl;

  @override
  State<CardAuthenticationScreen> createState() =>
      _CardAuthenticationScreenState();
}

class _CardAuthenticationScreenState extends State<CardAuthenticationScreen> {
  late final WebViewController _web;
  int _progress = 0;
  bool _failed = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (value) {
            if (mounted) setState(() => _progress = value);
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame != false) {
              setState(() => _failed = true);
            }
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null || !PaymobCardGateway.isSecureChallengeUrl(uri)) {
              return NavigationDecision.prevent;
            }
            if (request.isMainFrame &&
                uri.host == 'accept.paymob.com' &&
                uri.path.startsWith('/api/acceptance/post_pay')) {
              _close();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      );
    if (PaymobCardGateway.isSecureChallengeUrl(widget.challengeUrl)) {
      _web.loadRequest(widget.challengeUrl);
    } else {
      _failed = true;
    }
  }

  void _close() {
    if (!mounted || _closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.cardBankVerification),
        leading: CloseButton(onPressed: _close),
      ),
      body: Column(
        children: [
          if (_progress < 100 && !_failed)
            LinearProgressIndicator(value: _progress / 100),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _failed ? l.cardBankLoadFailed : l.cardBankVerificationHint,
            ),
          ),
          if (!_failed) Expanded(child: WebViewWidget(controller: _web)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: TextButton(onPressed: _close, child: Text(l.cardCheckStatus)),
        ),
      ),
    );
  }
}
