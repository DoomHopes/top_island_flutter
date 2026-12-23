import '../../core/result/result.dart';

/// Контракт управления автозапуском приложения при старте Windows.
abstract interface class StartupRepository {
  /// Проверяет, включён ли автозапуск в реестре текущего пользователя.
  Future<Result<bool>> isRunOnStartupEnabled();

  /// Включает или отключает автозапуск приложения при входе в Windows.
  Future<Result<bool>> setRunOnStartup(bool enabled);
}

