import '../../core/result/result.dart';
import '../entities/island_settings.dart';

/// Контракт локального сохранения и загрузки пользовательских настроек.
abstract interface class SettingsRepository {
  /// Загружает сохранённые настройки или возвращает значения по умолчанию.
  Future<Result<IslandSettings>> loadSettings();

  /// Сохраняет настройки на диск.
  Future<Result<void>> saveSettings(IslandSettings settings);
}

