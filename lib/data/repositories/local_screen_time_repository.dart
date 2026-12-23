import '../../core/result/result.dart';
import '../../domain/entities/app_usage_summary.dart';
import '../../domain/repositories/screen_time_repository.dart';
import '../../domain/usecases/aggregate_daily_usage_usecase.dart';
import '../datasources/local_json_storage_datasource.dart';
import '../datasources/windows_native_datasource.dart';

/// Репозиторий трекинга активного окна и локального хранения экранного времени.
final class LocalScreenTimeRepository implements ScreenTimeRepository {
  const LocalScreenTimeRepository({
    required this._nativeDataSource,
    required this._storageDataSource,
  });

  final NativeBridgeDataSource _nativeDataSource;
  final JsonStorageDataSource _storageDataSource;

  String _fileNameForDate(String dateKey) => 'screen_time_$dateKey.json';

  @override
  Future<Result<ActiveAppSnapshot?>> getActiveApp() async {
    final raw = await _nativeDataSource
        .invoke<Map<Object?, Object?>>('getActiveAppInfo');
    return raw.map((map) {
      if (map == null) return null;
      final processName = (map['processName'] as String?)?.trim() ?? '';
      if (processName.isEmpty) return null;
      final windowTitle = (map['windowTitle'] as String?) ?? '';
      return ActiveAppSnapshot(
        processName: processName,
        displayName: AggregateDailyUsageUseCase.resolveDisplayName(processName),
        windowTitle: windowTitle,
      );
    });
  }

  @override
  Future<Result<Map<String, int>>> loadDailySeconds(String dateKey) async {
    final raw = await _storageDataSource.readJson(_fileNameForDate(dateKey));
    return raw.map((map) {
      if (map == null) {
        return const <String, int>{};
      }
      final parsed = <String, int>{};
      for (final entry in map.entries) {
        final value = entry.value;
        if (value is num && value > 0) {
          parsed[entry.key] = value.toInt();
        }
      }
      return Map<String, int>.unmodifiable(parsed);
    });
  }

  @override
  Future<Result<void>> saveDailySeconds(
    String dateKey,
    Map<String, int> secondsByProcess,
  ) {
    final payload = <String, Object?>{
      for (final entry in secondsByProcess.entries) entry.key: entry.value,
    };
    return _storageDataSource.writeJson(_fileNameForDate(dateKey), payload);
  }
}
