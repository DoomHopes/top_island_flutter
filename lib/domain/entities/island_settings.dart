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
  });

  /// Настройки по умолчанию при первом запуске.
  static final IslandSettings defaults = IslandSettings(
    themeConfig: IslandThemeConfig.defaultConfig,
    use24HourClock: true,
    autoHideInFullscreen: true,
    messengerAlertsEnabled: true,
    doNotDisturb: false,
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

  IslandSettings copyWith({
    IslandThemeConfig? themeConfig,
    bool? use24HourClock,
    bool? autoHideInFullscreen,
    bool? messengerAlertsEnabled,
    bool? doNotDisturb,
  }) {
    return IslandSettings(
      themeConfig: themeConfig ?? this.themeConfig,
      use24HourClock: use24HourClock ?? this.use24HourClock,
      autoHideInFullscreen:
          autoHideInFullscreen ?? this.autoHideInFullscreen,
      messengerAlertsEnabled:
          messengerAlertsEnabled ?? this.messengerAlertsEnabled,
      doNotDisturb: doNotDisturb ?? this.doNotDisturb,
    );
  }
}

