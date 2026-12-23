import '../../domain/entities/island_settings.dart';
import '../../domain/entities/island_theme_config.dart';

/// DTO сериализации и десериализации [IslandSettings] в JSON.
abstract final class IslandSettingsDto {
  /// Восстанавливает [IslandSettings] из JSON с безопасными значениями по умолчанию.
  static IslandSettings fromJson(Map<String, Object?> json) {
    final defaults = IslandSettings.defaults;

    final presetName = json['themePreset'] as String?;
    final preset = IslandThemePreset.values.firstWhere(
      (p) => p.name == presetName,
      orElse: () => defaults.themeConfig.preset,
    );

    final shapeName = json['shapeMode'] as String?;
    final shapeMode = IslandShapeMode.values.firstWhere(
      (s) => s.name == shapeName,
      orElse: () => defaults.themeConfig.shapeMode,
    );

    final opacityRaw = json['opacity'];
    final opacity = opacityRaw is num
        ? opacityRaw.toDouble()
        : defaults.themeConfig.opacity;

    final accentRaw = json['customAccentArgb'];
    final customAccentArgb = accentRaw is int ? accentRaw : null;

    return IslandSettings(
      themeConfig: IslandThemeConfig.validated(
        preset: preset,
        shapeMode: shapeMode,
        opacity: opacity,
        customAccentArgb: customAccentArgb,
      ),
      use24HourClock: json['use24HourClock'] is bool
          ? json['use24HourClock']! as bool
          : defaults.use24HourClock,
      autoHideInFullscreen: json['autoHideInFullscreen'] is bool
          ? json['autoHideInFullscreen']! as bool
          : defaults.autoHideInFullscreen,
      messengerAlertsEnabled: json['messengerAlertsEnabled'] is bool
          ? json['messengerAlertsEnabled']! as bool
          : defaults.messengerAlertsEnabled,
      doNotDisturb: json['doNotDisturb'] is bool
          ? json['doNotDisturb']! as bool
          : defaults.doNotDisturb,
      runOnStartup: json['runOnStartup'] is bool
          ? json['runOnStartup']! as bool
          : defaults.runOnStartup,
      suppressWindowsActionCenter: json['suppressWindowsActionCenter'] is bool
          ? json['suppressWindowsActionCenter']! as bool
          : defaults.suppressWindowsActionCenter,
      onlyMessengerNotifications: json['onlyMessengerNotifications'] is bool
          ? json['onlyMessengerNotifications']! as bool
          : defaults.onlyMessengerNotifications,
    );
  }

  /// Преобразует [IslandSettings] в JSON-карту.
  static Map<String, Object?> toJson(IslandSettings settings) {
    return <String, Object?>{
      'themePreset': settings.themeConfig.preset.name,
      'shapeMode': settings.themeConfig.shapeMode.name,
      'opacity': settings.themeConfig.opacity,
      'customAccentArgb': settings.themeConfig.customAccentArgb,
      'use24HourClock': settings.use24HourClock,
      'autoHideInFullscreen': settings.autoHideInFullscreen,
      'messengerAlertsEnabled': settings.messengerAlertsEnabled,
      'doNotDisturb': settings.doNotDisturb,
      'runOnStartup': settings.runOnStartup,
      'suppressWindowsActionCenter': settings.suppressWindowsActionCenter,
      'onlyMessengerNotifications': settings.onlyMessengerNotifications,
    };
  }
}

