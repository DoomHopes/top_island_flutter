import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/messenger_alert.dart';
import '../../../domain/entities/system_notification.dart';
import '../../theme/island_theme_presets.dart';

/// Вкладка центра уведомлений внутри Top Island.
class NotificationsTab extends StatelessWidget {
  const NotificationsTab({
    super.key,
    required this.palette,
    required this.accessStatus,
    required this.notifications,
    required this.suppressWindowsActionCenter,
    required this.onOpenMessenger,
    required this.onDismissNotification,
    required this.onMuteSender,
    required this.onClearAll,
    required this.onRefreshAccess,
    required this.onOpenSystemSettings,
    required this.isTestBarOpen,
    required this.onToggleTestBar,
    required this.onSendTestNotification,
  });

  final IslandPalette palette;
  final NotificationAccessStatus accessStatus;
  final List<SystemNotification> notifications;
  final bool suppressWindowsActionCenter;
  final ValueChanged<MessengerKind> onOpenMessenger;
  final ValueChanged<int> onDismissNotification;
  final ValueChanged<String> onMuteSender;
  final VoidCallback onClearAll;
  final VoidCallback onRefreshAccess;
  final VoidCallback onOpenSystemSettings;
  final bool isTestBarOpen;
  final VoidCallback onToggleTestBar;
  final ValueChanged<TestNotificationPreset> onSendTestNotification;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: <Widget>[
          _NotificationsHeader(
            palette: palette,
            count: notifications.length,
            suppressWindowsActionCenter: suppressWindowsActionCenter,
            isTestBarOpen: isTestBarOpen,
            onClearAll: onClearAll,
            onOpenWindowsSettings: onOpenSystemSettings,
            onToggleTestBar: onToggleTestBar,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: isTestBarOpen
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _TestNotificationBar(
                      palette: palette,
                      onSelect: onSendTestNotification,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: switch (accessStatus) {
              NotificationAccessAllowed() => _NotificationsFeed(
                  palette: palette,
                  notifications: notifications,
                  onOpenMessenger: onOpenMessenger,
                  onDismissNotification: onDismissNotification,
                  onMuteSender: onMuteSender,
                ),
              NotificationAccessNeedsMsix() => _AccessInfoBanner(
                  palette: palette,
                  icon: Icons.inventory_2_rounded,
                  title: 'Требуется запуск через MSIX-пакет',
                  description:
                      'Windows разрешает перехват и очистку бокового меню только при запуске установленного MSIX-приложения Top Island.',
                  primaryLabel: 'Проверить снова',
                  onPrimaryTap: onRefreshAccess,
                ),
              NotificationAccessDenied() => _AccessInfoBanner(
                  palette: palette,
                  icon: Icons.notifications_off_rounded,
                  title: 'Нет доступа к уведомлениям Windows',
                  description:
                      'Разрешите Top Island доступ к уведомлениям в параметрах конфиденциальности Windows.',
                  primaryLabel: 'Открыть параметры',
                  onPrimaryTap: onOpenSystemSettings,
                ),
              NotificationAccessUnknown() => _AccessInfoBanner(
                  palette: palette,
                  icon: Icons.notifications_active_outlined,
                  title: 'Подключение к уведомлениям Windows…',
                  description:
                      'Нажмите «Проверить» или откройте параметры уведомлений Windows.',
                  primaryLabel: 'Проверить',
                  onPrimaryTap: onRefreshAccess,
                ),
            },
          ),
        ],
      ),
    );
  }
}

class _NotificationsHeader extends StatelessWidget {
  const _NotificationsHeader({
    required this.palette,
    required this.count,
    required this.suppressWindowsActionCenter,
    required this.isTestBarOpen,
    required this.onClearAll,
    required this.onOpenWindowsSettings,
    required this.onToggleTestBar,
  });

  final IslandPalette palette;
  final int count;
  final bool suppressWindowsActionCenter;
  final bool isTestBarOpen;
  final VoidCallback onClearAll;
  final VoidCallback onOpenWindowsSettings;
  final VoidCallback onToggleTestBar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Уведомления ($count)',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                suppressWindowsActionCenter
                    ? 'Чтобы не мигали баннеры ОС — выключите их в Windows'
                    : 'Дублируются в боковом меню Windows',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.textMuted, fontSize: 10),
              ),
            ],
          ),
        ),
        _TestToggleButton(
          palette: palette,
          isOpen: isTestBarOpen,
          onTap: onToggleTestBar,
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: 'Настройки уведомлений Windows',
          child: IconButton(
            onPressed: onOpenWindowsSettings,
            icon: Icon(
              Icons.tune_rounded,
              size: 15,
              color: palette.textSecondary,
            ),
            constraints: const BoxConstraints.tightFor(width: 26, height: 26),
            padding: EdgeInsets.zero,
            splashRadius: 13,
          ),
        ),
        if (count > 0)
          TextButton.icon(
            onPressed: onClearAll,
            style: TextButton.styleFrom(
              foregroundColor: palette.textSecondary,
              minimumSize: const Size(0, 26),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: const Icon(Icons.clear_all_rounded, size: 15),
            label: const Text('Очистить', style: TextStyle(fontSize: 11)),
          ),
      ],
    );
  }
}

class _TestToggleButton extends StatelessWidget {
  const _TestToggleButton({
    required this.palette,
    required this.isOpen,
    required this.onTap,
  });

  final IslandPalette palette;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Отправить тестовое уведомление',
      child: Material(
        color: isOpen
            ? palette.accent.withValues(alpha: 0.30)
            : palette.accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: palette.accent.withValues(alpha: isOpen ? 0.75 : 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.bolt_rounded, size: 13, color: palette.accent),
                const SizedBox(width: 3),
                Text(
                  'Тест',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Встроенная панель выбора тестового уведомления (не создаёт Overlay и не сворачивает остров).
class _TestNotificationBar extends StatelessWidget {
  const _TestNotificationBar({
    required this.palette,
    required this.onSelect,
  });

  final IslandPalette palette;
  final ValueChanged<TestNotificationPreset> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: palette.background.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _TestPresetChip(
              palette: palette,
              icon: Icons.send_rounded,
              color: const Color(0xFF2AABEE),
              label: 'Telegram',
              onTap: () => onSelect(TestNotificationPreset.telegram),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _TestPresetChip(
              palette: palette,
              icon: Icons.forum_rounded,
              color: const Color(0xFF5865F2),
              label: 'Discord',
              onTap: () => onSelect(TestNotificationPreset.discord),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _TestPresetChip(
              palette: palette,
              icon: Icons.notifications_active_rounded,
              color: palette.accent,
              label: 'Система',
              onTap: () => onSelect(TestNotificationPreset.system),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _TestPresetChip(
              palette: palette,
              icon: Icons.call_rounded,
              color: const Color(0xFF34C759),
              label: 'Звонок',
              onTap: () => onSelect(TestNotificationPreset.incomingCall),
            ),
          ),
        ],
      ),
    );
  }
}

class _TestPresetChip extends StatelessWidget {
  const _TestPresetChip({
    required this.palette,
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IslandPalette palette;
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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

class _NotificationsFeed extends StatelessWidget {
  const _NotificationsFeed({
    required this.palette,
    required this.notifications,
    required this.onOpenMessenger,
    required this.onDismissNotification,
    required this.onMuteSender,
  });

  final IslandPalette palette;
  final List<SystemNotification> notifications;
  final ValueChanged<MessengerKind> onOpenMessenger;
  final ValueChanged<int> onDismissNotification;
  final ValueChanged<String> onMuteSender;

  @override
  Widget build(BuildContext context) {
    if (notifications.isEmpty) {
      return Center(
        child: Text(
          'Новых уведомлений пока нет',
          style: TextStyle(color: palette.textMuted, fontSize: 12),
        ),
      );
    }

    return ListView.separated(
      itemCount: notifications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final item = notifications[index];
        return TweenAnimationBuilder<double>(
          key: ValueKey<int>(item.id),
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, (1.0 - value) * -8),
                child: child,
              ),
            );
          },
          child: _NotificationCard(
            palette: palette,
            item: item,
            onTap: item.messengerKind != null
                ? () => onOpenMessenger(item.messengerKind!)
                : null,
            onMute: () {
              onMuteSender(item.title);
              onDismissNotification(item.id);
            },
            onDismiss: () => onDismissNotification(item.id),
          ),
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.palette,
    required this.item,
    required this.onTap,
    required this.onMute,
    required this.onDismiss,
  });

  final IslandPalette palette;
  final SystemNotification item;
  final VoidCallback? onTap;
  final VoidCallback onMute;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (item.messengerKind) {
      MessengerKind.telegram => (Icons.send_rounded, const Color(0xFF2AABEE)),
      MessengerKind.discord => (Icons.forum_rounded, const Color(0xFF5865F2)),
      null => (Icons.notifications_rounded, palette.accent),
    };
    final timeStr =
        '${item.receivedAt.hour.toString().padLeft(2, '0')}:${item.receivedAt.minute.toString().padLeft(2, '0')}';

    return Material(
      color: palette.background.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: item.iconBytes != null
                    ? Image.memory(
                        item.iconBytes!,
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) =>
                            Icon(icon, color: color, size: 15),
                      )
                    : Icon(icon, color: color, size: 15),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          timeStr,
                          style: TextStyle(
                            color: palette.textMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    if (item.body.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        item.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Tooltip(
                message: 'Замьютить «${item.title}» в Top Island',
                child: IconButton(
                  onPressed: onMute,
                  icon: Icon(
                    Icons.notifications_off_outlined,
                    size: 14,
                    color: palette.textMuted,
                  ),
                  constraints:
                      const BoxConstraints.tightFor(width: 24, height: 24),
                  padding: EdgeInsets.zero,
                  splashRadius: 12,
                ),
              ),
              IconButton(
                onPressed: onDismiss,
                icon: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: palette.textMuted,
                ),
                constraints: const BoxConstraints.tightFor(width: 24, height: 24),
                padding: EdgeInsets.zero,
                splashRadius: 12,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessInfoBanner extends StatelessWidget {
  const _AccessInfoBanner({
    required this.palette,
    required this.icon,
    required this.title,
    required this.description,
    required this.primaryLabel,
    required this.onPrimaryTap,
  });

  final IslandPalette palette;
  final IconData icon;
  final String title;
  final String description;
  final String primaryLabel;
  final VoidCallback onPrimaryTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 28, color: palette.accent),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary, fontSize: 11),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: onPrimaryTap,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                minimumSize: const Size(0, 30),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: Text(primaryLabel, style: const TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }
}

