import 'package:meta/meta.dart';

/// Состояние таймера обратного отсчёта.
@immutable
sealed class TimerStatus {
  const TimerStatus();
}

/// Таймер остановлен и ожидает запуска.
@immutable
final class TimerIdle extends TimerStatus {
  const TimerIdle();
}

/// Таймер активно отсчитывает время.
@immutable
final class TimerRunning extends TimerStatus {
  const TimerRunning();
}

/// Таймер поставлен на паузу.
@immutable
final class TimerPaused extends TimerStatus {
  const TimerPaused();
}

/// Таймер завершил отсчёт.
@immutable
final class TimerFinished extends TimerStatus {
  const TimerFinished();
}

/// Неизменяемое состояние сессии таймера.
@immutable
final class TimerSession {
  const TimerSession._({
    required this.totalDuration,
    required this.remainingDuration,
    required this.status,
  });

  /// Создаёт валидированную сессию таймера (отрицательные длительности обнуляются).
  factory TimerSession.validated({
    required Duration totalDuration,
    required Duration remainingDuration,
    required TimerStatus status,
  }) {
    final safeTotal =
        totalDuration.isNegative ? Duration.zero : totalDuration;
    final clampedRemaining = remainingDuration.isNegative
        ? Duration.zero
        : (remainingDuration > safeTotal ? safeTotal : remainingDuration);

    return TimerSession._(
      totalDuration: safeTotal,
      remainingDuration: clampedRemaining,
      status: status,
    );
  }

  /// Начальная сессия таймера по умолчанию (5 минут).
  static final TimerSession initial = TimerSession.validated(
    totalDuration: const Duration(minutes: 5),
    remainingDuration: const Duration(minutes: 5),
    status: const TimerIdle(),
  );

  /// Заданная длительность таймера.
  final Duration totalDuration;

  /// Оставшееся время.
  final Duration remainingDuration;

  /// Текущий статус таймера.
  final TimerStatus status;

  /// Признак активного или приостановленного таймера для отображения в пилюле.
  bool get isActive => status is TimerRunning || status is TimerPaused;

  /// Прогресс выполнения таймера в диапазоне `0.0..1.0`.
  double get progress {
    if (totalDuration.inMilliseconds <= 0) {
      return 0;
    }
    return (1.0 -
            (remainingDuration.inMilliseconds / totalDuration.inMilliseconds))
        .clamp(0.0, 1.0);
  }

  TimerSession copyWith({
    Duration? totalDuration,
    Duration? remainingDuration,
    TimerStatus? status,
  }) {
    return TimerSession.validated(
      totalDuration: totalDuration ?? this.totalDuration,
      remainingDuration: remainingDuration ?? this.remainingDuration,
      status: status ?? this.status,
    );
  }
}

