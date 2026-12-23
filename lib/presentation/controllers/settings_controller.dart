import 'package:flutter/foundation.dart';

import '../../core/logging/app_logger.dart';
import '../../domain/entities/island_settings.dart';
import '../../domain/entities/island_theme_config.dart';
import '../../domain/entities/sound_effect_kind.dart';
import '../../domain/repositories/dnd_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/sound_repository.dart';
import '../../domain/repositories/startup_repository.dart';
import '../../domain/repositories/system_notification_repository.dart';
import '../theme/island_theme_presets.dart';

/// Контроллер настроек, тем оформления, звуков, автозапуска и режима «Не беспокоить».
final class SettingsController extends ChangeNotifier {
  SettingsController({
    required this._settingsRepository,
    required this._dndRepository,
    required this._startupRepository,
    required this._soundRepository,
    this._systemNotificationRepository,
    this._logger,
  });

  final SettingsRepository _settingsRepository;
  final DndRepository _dndRepository;
  final StartupRepository _startupRepository;
  final SoundRepository _soundRepository;
  final SystemNotificationRepository? _systemNotificationRepository;
  final AppLogger? _logger;

  IslandSettings _settings = IslandSettings.defaults;

  /// Текущие настройки приложения.
  IslandSettings get settings => _settings;

  /// Активная цветовая палитра, вычисленная из текущих настроек темы.
  IslandPalette get palette => IslandThemePresets.resolve(_settings.themeConfig);

  /// Загружает настройки из локального хранилища и сверяет статус автозапуска Windows.
  Future<void> initialize() async {
    final loaded = await _settingsRepository.loadSettings();
    final value = loaded.valueOrNull;
    if (value != null) {
      _settings = value;
    }

    final startupResult = await _startupRepository.isRunOnStartupEnabled();
    final actualStartup = startupResult.valueOrNull;
    if (actualStartup != null && actualStartup != _settings.runOnStartup) {
      _settings = _settings.copyWith(runOnStartup: actualStartup);
    }
    notifyListeners();
  }

  /// Переключает режим «Не беспокоить» в один клик и синхронизирует с Windows.
  Future<void> toggleDoNotDisturb() async {
    final nextValue = !_settings.doNotDisturb;
    _settings = _settings.copyWith(doNotDisturb: nextValue);
    _logger?.info('Режим DND: ${nextValue ? 'включён' : 'выключен'}');
    if (nextValue) {
      await _soundRepository.stop();
    }
    notifyListeners();
    await _dndRepository.setSystemDnd(nextValue);
    await _settingsRepository.saveSettings(_settings);
  }

  /// Выбирает встроенный пресет темы (сбрасывает ручной акцент, чтобы показать цвет пресета).
  Future<void> selectThemePreset(IslandThemePreset preset) async {
    _settings = _settings.copyWith(
      themeConfig: _settings.themeConfig.copyWith(
        preset: preset,
        clearCustomAccent: true,
      ),
    );
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Задаёт пользовательский акцентный цвет (`null` — вернуть цвет пресета).
  Future<void> setCustomAccent(int? argb) async {
    _settings = _settings.copyWith(
      themeConfig: argb == null
          ? _settings.themeConfig.copyWith(clearCustomAccent: true)
          : _settings.themeConfig.copyWith(customAccentArgb: argb),
    );
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Изменяет непрозрачность фона острова (`0.45..1.0`).
  Future<void> setOpacity(double opacity) async {
    _settings = _settings.copyWith(
      themeConfig: _settings.themeConfig.copyWith(opacity: opacity),
    );
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Переключает геометрию острова (`Island` / `Notch`).
  Future<void> setShapeMode(IslandShapeMode shapeMode) async {
    _settings = _settings.copyWith(
      themeConfig: _settings.themeConfig.copyWith(shapeMode: shapeMode),
    );
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Переключает формат часов (24 ч / 12 ч).
  Future<void> setUse24HourClock(bool value) async {
    _settings = _settings.copyWith(use24HourClock: value);
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Включает или отключает автоскрытие в играх и полноэкранном режиме.
  Future<void> setAutoHideInFullscreen(bool value) async {
    _settings = _settings.copyWith(autoHideInFullscreen: value);
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Включает или отключает оповещения из Telegram и Discord.
  Future<void> setMessengerAlertsEnabled(bool value) async {
    _settings = _settings.copyWith(messengerAlertsEnabled: value);
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Включает или отключает автозапуск приложения при старте Windows.
  Future<void> setRunOnStartup(bool value) async {
    final applied = await _startupRepository.setRunOnStartup(value);
    final resolvedValue =
        (applied.valueOrNull ?? false) ? value : _settings.runOnStartup;
    _settings = _settings.copyWith(runOnStartup: resolvedValue);
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Включает или отключает автоматическое удаление перехваченных уведомлений из бокового меню Windows.
  Future<void> setSuppressWindowsActionCenter(bool value) async {
    _settings = _settings.copyWith(suppressWindowsActionCenter: value);
    _logger?.info(
      'Очистка бокового меню и баннеров Windows: ${value ? 'вкл' : 'выкл'}',
    );
    if (!value) {
      await _systemNotificationRepository?.restoreWindowsBanners();
    }
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Переключает фильтрацию уведомлений (только Telegram и Discord или все приложения ОС).
  Future<void> setOnlyMessengerNotifications(bool value) async {
    _settings = _settings.copyWith(onlyMessengerNotifications: value);
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Включает или отключает звуки уведомлений и звонков.
  Future<void> setSoundsEnabled(bool value) async {
    _settings = _settings.copyWith(soundsEnabled: value);
    if (!value) {
      await _soundRepository.stop();
    }
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Добавляет заголовок чата/канала в локальный чёрный список (mute внутри острова).
  Future<void> muteSender(String senderTitle) async {
    final normalized = senderTitle.trim();
    if (normalized.isEmpty) return;
    final lower = normalized.toLowerCase();
    if (_settings.mutedSenders.any((s) => s.toLowerCase() == lower)) return;

    _settings = _settings.copyWith(
      mutedSenders: <String>[..._settings.mutedSenders, normalized],
    );
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Очищает локальный список заглушённых чатов.
  Future<void> clearMutedSenders() async {
    if (_settings.mutedSenders.isEmpty) return;
    _settings = _settings.copyWith(mutedSenders: const <String>[]);
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Открывает системный выбор `.wav` файла для Telegram, Discord или звонка.
  Future<void> pickCustomSound(SoundEffectKind kind) async {
    final picked = await _soundRepository.pickCustomWavFile();
    final path = picked.valueOrNull;
    if (path == null || path.trim().isEmpty) return;

    _settings = switch (kind) {
      SoundEffectKind.telegramMessage =>
        _settings.copyWith(telegramSoundPath: path),
      SoundEffectKind.discordMessage =>
        _settings.copyWith(discordSoundPath: path),
      SoundEffectKind.incomingCall => _settings.copyWith(callSoundPath: path),
      _ => _settings,
    };
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
    await testSound(kind);
  }

  /// Сбрасывает пользовательский звук к встроенному `.wav`.
  Future<void> resetCustomSound(SoundEffectKind kind) async {
    _settings = switch (kind) {
      SoundEffectKind.telegramMessage =>
        _settings.copyWith(clearTelegramSound: true),
      SoundEffectKind.discordMessage =>
        _settings.copyWith(clearDiscordSound: true),
      SoundEffectKind.incomingCall => _settings.copyWith(clearCallSound: true),
      _ => _settings,
    };
    notifyListeners();
    await _settingsRepository.saveSettings(_settings);
  }

  /// Проигрывает тестовый звук для выбранного источника.
  Future<void> testSound(SoundEffectKind kind) async {
    final customPath = customSoundPathFor(kind);
    await _soundRepository.play(kind, customPath: customPath, loop: false);
  }

  /// Возвращает сохранённый путь к пользовательскому `.wav` (если задан).
  String? customSoundPathFor(SoundEffectKind kind) {
    return switch (kind) {
      SoundEffectKind.telegramMessage => _settings.telegramSoundPath,
      SoundEffectKind.discordMessage => _settings.discordSoundPath,
      SoundEffectKind.incomingCall => _settings.callSoundPath,
      _ => null,
    };
  }
}
