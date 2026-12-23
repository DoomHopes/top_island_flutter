import 'package:material_ui/material_ui.dart';

import '../../domain/entities/messenger_alert.dart';
import '../controllers/island_shell_controller.dart';
import '../theme/island_theme_presets.dart';

/// Компактный всплывающий баннер оповещений (Telegram, Discord, таймер).
class AlertBannerView extends StatelessWidget {
  const AlertBannerView({
    super.key,
    required this.palette,
    required this.banner,
    required this.onTap,
    required this.onDismiss,
  });

  final IslandPalette palette;
  final IslandBanner banner;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color badgeColor, String title, String subtitle) =
        switch (banner) {
      MessengerIslandBanner(:final alert) => (
          alert.kind == MessengerKind.telegram
              ? Icons.send_rounded
              : Icons.forum_rounded,
          alert.kind == MessengerKind.telegram
              ? const Color(0xFF2AABEE)
              : const Color(0xFF5865F2),
          alert.title,
          alert.subtitle,
        ),
      SystemNotificationBanner(:final notification) => (
          switch (notification.messengerKind) {
            MessengerKind.telegram => Icons.send_rounded,
            MessengerKind.discord => Icons.forum_rounded,
            null => Icons.notifications_rounded,
          },
          switch (notification.messengerKind) {
            MessengerKind.telegram => const Color(0xFF2AABEE),
            MessengerKind.discord => const Color(0xFF5865F2),
            null => palette.accent,
          },
          notification.title,
          notification.body.isNotEmpty
              ? notification.body
              : notification.appName,
        ),
      TimerFinishedBanner() => (
          Icons.alarm_on_rounded,
          palette.success,
          'Таймер завершён',
          'Нажмите, чтобы открыть таймер',
        ),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: badgeColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onDismiss,
                icon: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: palette.textMuted,
                ),
                splashRadius: 14,
                constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
