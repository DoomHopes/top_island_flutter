import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/data/models/island_settings_dto.dart';
import 'package:top_island_flutter/domain/entities/island_settings.dart';
import 'package:top_island_flutter/domain/entities/island_theme_config.dart';

void main() {
  group('IslandSettingsDto', () {
    test('корректно сериализует и восстанавливает настройки', () {
      final original = IslandSettings(
        themeConfig: IslandThemeConfig.validated(
          preset: IslandThemePreset.deepOcean,
          shapeMode: IslandShapeMode.notch,
          opacity: 0.82,
          customAccentArgb: 0xFF10B981,
        ),
        use24HourClock: false,
        autoHideInFullscreen: true,
        messengerAlertsEnabled: false,
        doNotDisturb: true,
        runOnStartup: true,
        suppressWindowsActionCenter: false,
        onlyMessengerNotifications: true,
        soundsEnabled: false,
        mutedSenders: const <String>['Новости', 'Чат работы'],
        telegramSoundPath: r'C:\sounds\tg.wav',
        discordSoundPath: r'C:\sounds\dc.wav',
        callSoundPath: r'C:\sounds\call.wav',
      );

      final json = IslandSettingsDto.toJson(original);
      final restored = IslandSettingsDto.fromJson(json);

      expect(restored.themeConfig.preset, IslandThemePreset.deepOcean);
      expect(restored.themeConfig.shapeMode, IslandShapeMode.notch);
      expect(restored.themeConfig.opacity, closeTo(0.82, 0.0001));
      expect(restored.themeConfig.customAccentArgb, 0xFF10B981);
      expect(restored.use24HourClock, isFalse);
      expect(restored.autoHideInFullscreen, isTrue);
      expect(restored.messengerAlertsEnabled, isFalse);
      expect(restored.doNotDisturb, isTrue);
      expect(restored.runOnStartup, isTrue);
      expect(restored.suppressWindowsActionCenter, isFalse);
      expect(restored.onlyMessengerNotifications, isTrue);
      expect(restored.soundsEnabled, isFalse);
      expect(restored.mutedSenders, <String>['Новости', 'Чат работы']);
      expect(restored.telegramSoundPath, r'C:\sounds\tg.wav');
      expect(restored.discordSoundPath, r'C:\sounds\dc.wav');
      expect(restored.callSoundPath, r'C:\sounds\call.wav');
    });

    test('безопасно откатывается к значениям по умолчанию при битых полях', () {
      final restored = IslandSettingsDto.fromJson(const <String, Object?>{
        'themePreset': 'unknown_preset',
        'opacity': 5.0,
        'doNotDisturb': 'not_a_bool',
      });

      expect(restored.themeConfig.preset, IslandThemePreset.obsidianDark);
      expect(restored.themeConfig.opacity, 1.0);
      expect(restored.doNotDisturb, isFalse);
    });
  });
}

