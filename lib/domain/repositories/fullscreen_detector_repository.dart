import '../../core/result/result.dart';

/// Контракт определения полноэкранного режима и запущенных игр.
abstract interface class FullscreenDetectorRepository {
  /// Возвращает `true`, если в данный момент активно полноэкранное приложение или игра.
  Future<Result<bool>> isFullscreenActive();
}

