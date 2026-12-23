import 'package:material_ui/material_ui.dart';

import '../../core/di/app_composition_root.dart';
import '../../domain/entities/messenger_alert.dart';
import '../controllers/island_shell_controller.dart';
import '../theme/island_theme_presets.dart';
import 'tabs/calendar_tab.dart';
import 'tabs/home_media_tab.dart';
import 'tabs/notes_tab.dart';
import 'tabs/notifications_tab.dart';
import 'tabs/screen_time_tab.dart';
import 'tabs/themes_settings_tab.dart';
import 'tabs/timer_stopwatch_tab.dart';

/// Раскрытый интерфейс динамического острова с верхней панелью вкладок и DND.
class ExpandedIslandView extends StatelessWidget {
  const ExpandedIslandView({
    super.key,
    required this.root,
    required this.palette,
  });

  final AppCompositionRoot root;
  final IslandPalette palette;

  @override
  Widget build(BuildContext context) {
    final shell = root.shellController;
    final settings = root.settingsController.settings;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        children: <Widget>[
          _ExpandedTopBar(
            palette: palette,
            activeTab: shell.activeTab,
            doNotDisturb: settings.doNotDisturb,
            notificationsCount: root.notificationsController.count,
            onSelectTab: shell.selectTab,
            onOpenLogs: shell.openLogs,
            onToggleDnd: root.settingsController.toggleDoNotDisturb,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _ActiveTabBody(
              root: root,
              palette: palette,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandedTopBar extends StatelessWidget {
  const _ExpandedTopBar({
    required this.palette,
    required this.activeTab,
    required this.doNotDisturb,
    required this.notificationsCount,
    required this.onSelectTab,
    required this.onOpenLogs,
    required this.onToggleDnd,
  });

  final IslandPalette palette;
  final IslandTab activeTab;
  final bool doNotDisturb;
  final int notificationsCount;
  final ValueChanged<IslandTab> onSelectTab;
  final VoidCallback onOpenLogs;
  final VoidCallback onToggleDnd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _TabPillButton(
                  palette: palette,
                  icon: Icons.music_note_rounded,
                  label: 'Главный',
                  selected: activeTab == IslandTab.home,
                  onTap: () => onSelectTab(IslandTab.home),
                ),
                _TabPillButton(
                  palette: palette,
                  icon: Icons.calendar_month_rounded,
                  label: 'Календарь',
                  selected: activeTab == IslandTab.calendar,
                  onTap: () => onSelectTab(IslandTab.calendar),
                ),
                _TabPillButton(
                  palette: palette,
                  icon: Icons.timer_rounded,
                  label: 'Таймер',
                  selected: activeTab == IslandTab.timer,
                  onTap: () => onSelectTab(IslandTab.timer),
                ),
                _TabPillButton(
                  palette: palette,
                  icon: Icons.notifications_rounded,
                  label: 'Уведомления',
                  selected: activeTab == IslandTab.notifications,
                  badgeCount: notificationsCount,
                  onTap: () => onSelectTab(IslandTab.notifications),
                ),
                // Вкладка «Заметки» временно скрыта из панели по запросу пользователя.
                _TabPillButton(
                  palette: palette,
                  icon: Icons.bar_chart_rounded,
                  label: 'Сводка',
                  selected: activeTab == IslandTab.screenTime,
                  onTap: () => onSelectTab(IslandTab.screenTime),
                ),
                _TabPillButton(
                  palette: palette,
                  icon: Icons.palette_rounded,
                  label: 'Темы',
                  selected: activeTab == IslandTab.themes,
                  onTap: () => onSelectTab(IslandTab.themes),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        _LogsQuickButton(
          palette: palette,
          onTap: onOpenLogs,
        ),
        const SizedBox(width: 6),
        _DndQuickButton(
          palette: palette,
          enabled: doNotDisturb,
          onTap: onToggleDnd,
        ),
      ],
    );
  }
}

class _TabPillButton extends StatelessWidget {
  const _TabPillButton({
    required this.palette,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IslandPalette palette;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected
              ? palette.accent.withValues(alpha: 0.22)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            splashFactory: NoSplash.splashFactory,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: palette.surface.withValues(alpha: 0.35),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        icon,
                        size: 15,
                        color:
                            selected ? palette.accent : palette.textSecondary,
                      ),
                      if (!selected && badgeCount > 0) ...<Widget>[
                        const SizedBox(width: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: palette.accent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$badgeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      if (selected) ...<Widget>[
                        const SizedBox(width: 5),
                        Text(
                          label,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogsQuickButton extends StatelessWidget {
  const _LogsQuickButton({
    required this.palette,
    required this.onTap,
  });

  final IslandPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Логи (Talker)',
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Icon(
              Icons.terminal_rounded,
              size: 14,
              color: palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DndQuickButton extends StatelessWidget {
  const _DndQuickButton({
    required this.palette,
    required this.enabled,
    required this.onTap,
  });

  final IslandPalette palette;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: enabled
          ? 'Режим «Не беспокоить» включён'
          : 'Включить «Не беспокоить»',
      child: Material(
        color: enabled
            ? palette.warning.withValues(alpha: 0.25)
            : palette.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  enabled
                      ? Icons.do_not_disturb_on_rounded
                      : Icons.do_not_disturb_off_outlined,
                  size: 14,
                  color: enabled ? palette.warning : palette.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  'DND',
                  style: TextStyle(
                    color: enabled ? palette.warning : palette.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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

class _ActiveTabBody extends StatelessWidget {
  const _ActiveTabBody({
    required this.root,
    required this.palette,
  });

  final AppCompositionRoot root;
  final IslandPalette palette;

  @override
  Widget build(BuildContext context) {
    final shell = root.shellController;
    final settingsCtrl = root.settingsController;
    final direction = shell.tabSlideDirection;

    final Widget tabContent = switch (shell.activeTab) {
      IslandTab.home => HomeMediaTab(
          key: const ValueKey<IslandTab>(IslandTab.home),
          palette: palette,
          now: shell.now,
          use24HourClock: settingsCtrl.settings.use24HourClock,
          track: root.mediaController.track,
          systemMetrics: root.systemMetricsController.metrics,
          messengerWindows: root.messengerAlertController.windows,
          useSystemUnreadCounts:
              root.notificationsController.isSystemListenerActive,
          telegramUnreadCount: root.notificationsController
              .unreadCountFor(MessengerKind.telegram),
          discordUnreadCount: root.notificationsController
              .unreadCountFor(MessengerKind.discord),
          onCommand: root.mediaController.sendCommand,
          onOpenMessenger: (kind, hwnd) {
            root.notificationsController.markMessengerRead(kind);
            shell.openOrFocusMessenger(kind, hwnd: hwnd);
          },
        ),
      IslandTab.calendar => CalendarTab(
          key: const ValueKey<IslandTab>(IslandTab.calendar),
          palette: palette,
          month: root.calendarController.currentMonth,
          isCurrentMonth: root.calendarController.isCurrentMonthVisible,
          onPreviousMonth: root.calendarController.previousMonth,
          onNextMonth: root.calendarController.nextMonth,
          onGoToToday: root.calendarController.goToToday,
        ),
      IslandTab.timer => TimerStopwatchTab(
          key: const ValueKey<IslandTab>(IslandTab.timer),
          palette: palette,
          isStopwatchMode: shell.isStopwatchSubtab,
          onModeChanged: shell.setStopwatchSubtab,
          timerSession: root.timerController.session,
          onSetTimerPreset: root.timerController.setDuration,
          onAdjustTimer: root.timerController.adjustDuration,
          onToggleTimer: root.timerController.toggleStartPause,
          onResetTimer: root.timerController.reset,
          stopwatchSession: root.stopwatchController.session,
          onToggleStopwatch: root.stopwatchController.toggleStartPause,
          onLapStopwatch: root.stopwatchController.recordLap,
          onResetStopwatch: root.stopwatchController.reset,
        ),
      IslandTab.notifications => NotificationsTab(
          key: const ValueKey<IslandTab>(IslandTab.notifications),
          palette: palette,
          accessStatus: root.notificationsController.accessStatus,
          notifications: root.notificationsController.history,
          suppressWindowsActionCenter:
              settingsCtrl.settings.suppressWindowsActionCenter,
          onOpenMessenger: (kind) {
            root.notificationsController.markMessengerRead(kind);
            shell.openOrFocusMessenger(kind);
          },
          onDismissNotification: root.notificationsController.dismissItem,
          onMuteSender: settingsCtrl.muteSender,
          onClearAll: root.notificationsController.clearAll,
          onRefreshAccess: root.notificationsController.refreshAccessStatus,
          onOpenSystemSettings: root.notificationsController.openSystemSettings,
          isTestBarOpen: shell.isTestNotificationBarOpen,
          onToggleTestBar: shell.toggleTestNotificationBar,
          onSendTestNotification:
              root.notificationsController.triggerTestNotification,
        ),
      IslandTab.notes => NotesTab(
          key: const ValueKey<IslandTab>(IslandTab.notes),
          palette: palette,
          notes: root.notesController.notes,
          onAddNote: root.notesController.addNote,
          onToggleNote: root.notesController.toggleCompleted,
          onRemoveNote: root.notesController.removeNote,
          onClearCompleted: root.notesController.clearCompleted,
        ),
      IslandTab.screenTime => ScreenTimeTab(
          key: const ValueKey<IslandTab>(IslandTab.screenTime),
          palette: palette,
          summary: root.screenTimeController.summary,
          onResetToday: root.screenTimeController.resetToday,
        ),
      IslandTab.themes => ThemesSettingsTab(
          key: const ValueKey<IslandTab>(IslandTab.themes),
          palette: palette,
          settings: settingsCtrl.settings,
          onSelectPreset: settingsCtrl.selectThemePreset,
          onSelectAccent: settingsCtrl.setCustomAccent,
          onOpacityChanged: settingsCtrl.setOpacity,
          onShapeChanged: settingsCtrl.setShapeMode,
          onClockFormatChanged: settingsCtrl.setUse24HourClock,
          onAutoHideChanged: settingsCtrl.setAutoHideInFullscreen,
          onMessengerAlertsChanged: settingsCtrl.setMessengerAlertsEnabled,
          onRunOnStartupChanged: settingsCtrl.setRunOnStartup,
          onSuppressActionCenterChanged:
              settingsCtrl.setSuppressWindowsActionCenter,
          onOnlyMessengerNotificationsChanged:
              settingsCtrl.setOnlyMessengerNotifications,
          onSoundsEnabledChanged: settingsCtrl.setSoundsEnabled,
          onPickSound: settingsCtrl.pickCustomSound,
          onResetSound: settingsCtrl.resetCustomSound,
          onTestSound: settingsCtrl.testSound,
          onClearMutedSenders: settingsCtrl.clearMutedSenders,
          onOpenLogs: shell.openLogs,
        ),
    };

    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == ValueKey<IslandTab>(shell.activeTab);
          final beginOffset = isIncoming
              ? Offset(0.16 * direction, 0)
              : Offset(-0.12 * direction, 0);
          final slide = Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(animation);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
        child: tabContent,
      ),
    );
  }
}
