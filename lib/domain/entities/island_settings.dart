import 'package:meta/meta.dart';

import 'island_theme_config.dart';

/// Глобальные пользовательские настройки приложения.
@immutable
final class IslandSettings {
  const IslandSettings({
    required this.themeConfig,
    required this.use24HourClock,
    required this.autoHideInFullscreen,
    required this.messengerAlertsEnabled,
    required this.doNotDisturb,
    required this.runOnStartup,
    required this.suppressWindowsActionCenter,
    required this.onlyMessengerNotifications,
  });

  /// Настройки по умолчанию при первом запуске.
  static final IslandSettings defaults = IslandSettings(
    themeConfig: IslandThemeConfig.defaultConfig,
    use24HourClock: true,
    autoHideInFullscreen: true,
    messengerAlertsEnabled: true,
    doNotDisturb: false,
    runOnStartup: false,
    suppressWindowsActionCenter: true,
    onlyMessengerNotifications: false,
  );

  /// Настройки оформления и формы острова.
  final IslandThemeConfig themeConfig;

  /// Использовать 24-часовой формат времени.
  final bool use24HourClock;

  /// Автоматически скрывать остров в играх и полноэкранных приложениях.
  final bool autoHideInFullscreen;

  /// Показывать всплывающие оповещения в острове.
  final bool messengerAlertsEnabled;

  /// Включён ли режим «Не беспокоить».
  final bool doNotDisturb;

  /// Запускать приложение автоматически при входе в Windows.
  final bool runOnStartup;

  /// Убирать перехваченные уведомления из бокового меню (Центра уведомлений) Windows.
  final bool suppressWindowsActionCenter;

  /// Показывать и убирать только уведомления Telegram и Discord (иначе — все уведомления ОС).
  final bool onlyMessengerNotifications;

  IslandSettings copyWith({
    IslandThemeConfig? themeConfig,
    bool? use24HourClock,
    bool? autoHideInFullscreen,
    bool? messengerAlertsEnabled,
    bool? doNotDisturb,
    bool? runOnStartup,
    bool? suppressWindowsActionCenter,
    bool? onlyMessengerNotifications,
  }) {
    return IslandSettings(
      themeConfig: themeConfig ?? this.themeConfig,
      use24HourClock: use24HourClock ?? this.use24HourClock,
      autoHideInFullscreen:
          autoHideInFullscreen ?? this.autoHideInFullscreen,
      messengerAlertsEnabled:
          messengerAlertsEnabled ?? this.messengerAlertsEnabled,
      doNotDisturb: doNotDisturb ?? this.doNotDisturb,
      runOnStartup: runOnStartup ?? this.runOnStartup,
      suppressWindowsActionCenter:
          suppressWindowsActionCenter ?? this.suppressWindowsActionCenter,
      onlyMessengerNotifications:
          onlyMessengerNotifications ?? this.onlyMessengerNotifications,
    );
  }
}

