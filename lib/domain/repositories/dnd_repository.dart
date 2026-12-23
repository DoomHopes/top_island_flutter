import '../../core/result/result.dart';

/// Контракт управления системным режимом «Не беспокоить» Windows.
abstract interface class DndRepository {
  /// Применяет состояние режима «Не беспокоить» на уровне ОС (если поддерживается).
  Future<Result<bool>> setSystemDnd(bool enabled);
}

