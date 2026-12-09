import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tabkha_logo.dart';
import 'notification_coordinator.dart';

/// Compact Stitch 09 toast. The whole notification opens its verified target.
class NotificationBanner extends StatelessWidget {
  const NotificationBanner({
    super.key,
    required this.intent,
    required this.onOpen,
    required this.onDismiss,
    this.now,
  });
  final NotificationIntent intent;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;
  final DateTime? now;

  String? _time(BuildContext context) {
    final occurred = intent.occurredAt;
    if (occurred == null) return null;
    final age = (now ?? DateTime.now()).difference(occurred);
    final locale = Localizations.localeOf(context).languageCode;
    if (!age.isNegative && age < const Duration(minutes: 1)) {
      return locale == 'ar' ? 'الآن' : 'now';
    }
    if (age >= const Duration(days: 1)) {
      return DateFormat.MMMd(locale).format(occurred.toLocal());
    }
    return DateFormat.jm(locale).format(occurred.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final large = MediaQuery.textScalerOf(context).scale(15) > 19;
    final timestamp = _time(context);
    return Dismissible(
      key: ValueKey('notification-${intent.eventId}'),
      direction: DismissDirection.up,
      onDismissed: (_) => onDismiss(),
      child: Material(
        key: const Key('notification-banner'),
        color: Colors.white,
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          liveRegion: true,
          button: true,
          label: l.notificationView,
          child: InkWell(
            key: const Key('notification-view'),
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 4, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.herb,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: ColorFiltered(
                              colorFilter: ColorFilter.mode(
                                Colors.white,
                                BlendMode.srcIn,
                              ),
                              child: TabkhaLogo(size: 27),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                intent.message.title,
                                maxLines: large ? null : 2,
                                overflow: large ? null : TextOverflow.ellipsis,
                                style: text.bodyMedium?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                              if (intent.message.body.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  intent.message.body,
                                  maxLines: large ? null : 2,
                                  overflow: large
                                      ? null
                                      : TextOverflow.ellipsis,
                                  style: text.bodyMedium?.copyWith(
                                    fontSize: 13,
                                    height: 1.5,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              if (timestamp != null && large) ...[
                                const SizedBox(height: 4),
                                Text(
                                  timestamp,
                                  style: text.labelSmall?.copyWith(
                                    color: AppColors.outline,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (timestamp != null && !large)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 8,
                            top: 6,
                          ),
                          child: Text(
                            timestamp,
                            style: text.labelSmall?.copyWith(
                              fontSize: 11,
                              color: AppColors.outline,
                            ),
                          ),
                        ),
                      Semantics(
                        key: const Key('notification-dismiss-label'),
                        label: l.close,
                        button: true,
                        child: IconButton(
                          key: const Key('notification-dismiss'),
                          onPressed: onDismiss,
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.close,
                            size: 17,
                            color: AppColors.outline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ExcludeSemantics(
                    child: Container(
                      width: 32,
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
