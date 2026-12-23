import '../../core/result/result.dart';
import '../entities/app_usage_summary.dart';

/// Контракт трекинга и хранения статистики экранного времени.
abstract interface class ScreenTimeRepository {
  /// Возвращает снимок активного окна ОС в текущий момент.
  Future<Result<ActiveAppSnapshot?>> getActiveApp();

  /// Загружает накопленные секунды по процессам за указанную дату (`YYYY-MM-DD`).
  Future<Result<Map<String, int>>> loadDailySeconds(String dateKey);

  /// Сохраняет накопленные секунды по процессам за указанную дату (`YYYY-MM-DD`).
  Future<Result<void>> saveDailySeconds(
    String dateKey,
    Map<String, int> secondsByProcess,
  );
}

