import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../services/mock/mock_commerce.dart';
import 'cook_order_widgets.dart' show orderButtonTextStyle;

/// Available only when main supplies the local mock commerce bundle.
class MockOrderTools extends StatefulWidget {
  const MockOrderTools({super.key});
  @override
  State<MockOrderTools> createState() => _MockOrderToolsState();
}

class _MockOrderToolsState extends State<MockOrderTools> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final commerce = context.read<MockCommerce?>();
    if (commerce == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return TextButton.icon(
      key: const Key('reload-mock-orders'),
      style: TextButton.styleFrom(textStyle: orderButtonTextStyle(context)),
      icon: const Icon(Icons.refresh),
      label: Text(l.mockReloadOrders),
      onPressed: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              var success = false;
              try {
                await commerce.reloadSamples();
                success = true;
              } catch (_) {
                success = false;
              } finally {
                if (mounted && context.mounted) {
                  setState(() => _busy = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success ? l.mockReloadSuccess : l.mockReloadError,
                      ),
                    ),
                  );
                }
              }
            },
    );
  }
}
