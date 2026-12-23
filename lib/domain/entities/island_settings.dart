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
  });

  /// Настройки по умолчанию при первом запуске.
  static final IslandSettings defaults = IslandSettings(
    themeConfig: IslandThemeConfig.defaultConfig,
    use24HourClock: true,
    autoHideInFullscreen: true,
    messengerAlertsEnabled: true,
    doNotDisturb: false,
    runOnStartup: false,
  );

  /// Настройки оформления и формы острова.
  final IslandThemeConfig themeConfig;

  /// Использовать 24-часовой формат времени.
  final bool use24HourClock;

  /// Автоматически скрывать остров в играх и полноэкранных приложениях.
  final bool autoHideInFullscreen;

  /// Показывать всплывающие оповещения из Telegram и Discord.
  final bool messengerAlertsEnabled;

  /// Включён ли режим «Не беспокоить».
  final bool doNotDisturb;

  /// Запускать приложение автоматически при входе в Windows.
  final bool runOnStartup;

  IslandSettings copyWith({
    IslandThemeConfig? themeConfig,
    bool? use24HourClock,
    bool? autoHideInFullscreen,
    bool? messengerAlertsEnabled,
    bool? doNotDisturb,
    bool? runOnStartup,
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
    );
  }
}

