import '../../core/result/result.dart';
import '../entities/messenger_alert.dart';

/// Контракт управления прозрачным нативным окном острова и его областью кликов.
abstract interface class WindowControlRepository {
  /// Обновляет интерактивный прямоугольник в логических координатах окна.
  /// Всё за пределами прямоугольника пропускает клики к нижележащим окнам.
  Future<Result<void>> setInteractiveRect({
    required double left,
    required double top,
    required double width,
    required double height,
    required double cornerRadius,
  });

  /// Скрывает или показывает системное окно острова (например, в полноэкранных играх).
  Future<Result<void>> setWindowVisible(bool visible);

  /// Переводит фокус на окно другого приложения по его `HWND`.
  Future<Result<void>> focusWindow(int hwnd);

  /// Разворачивает или запускает Telegram / Discord (даже если свёрнут в трей или не запущен).
  Future<Result<bool>> openOrFocusMessenger(
    MessengerKind kind, {
    int? hwnd,
  });

  /// Воспроизводит системный звуковой сигнал (например, завершение таймера).
  Future<Result<void>> playAlertSound();

  /// Завершает работу приложения (например, из трея).
  Future<Result<void>> quitApplication();
}

