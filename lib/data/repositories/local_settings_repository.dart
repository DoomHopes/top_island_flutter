import '../../core/result/result.dart';
import '../../domain/entities/island_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/local_json_storage_datasource.dart';
import '../models/island_settings_dto.dart';

/// Локальный репозиторий хранения настроек острова в `settings.json`.
final class LocalSettingsRepository implements SettingsRepository {
  const LocalSettingsRepository(this._storageDataSource);

  static const String _settingsFileName = 'settings.json';
  final JsonStorageDataSource _storageDataSource;

  @override
  Future<Result<IslandSettings>> loadSettings() async {
    final raw = await _storageDataSource.readJson(_settingsFileName);
    return switch (raw) {
      Success<Map<String, Object?>?>(:final value) => Success<IslandSettings>(
          value == null
              ? IslandSettings.defaults
              : IslandSettingsDto.fromJson(value),
        ),
      Failure<Map<String, Object?>?>(:final failure) =>
        Failure<IslandSettings>(failure),
    };
  }

  @override
  Future<Result<void>> saveSettings(IslandSettings settings) {
    return _storageDataSource.writeJson(
      _settingsFileName,
      IslandSettingsDto.toJson(settings),
    );
  }
}

