import 'package:meta/meta.dart';

/// Зафиксированный круг секундомера.
@immutable
final class StopwatchLap {
  const StopwatchLap({
    required this.index,
    required this.lapDuration,
    required this.totalDuration,
  });

  /// Порядковый номер круга (начиная с 1).
  final int index;

  /// Время конкретного круга.
  final Duration lapDuration;

  /// Общее время на момент фиксации круга.
  final Duration totalDuration;
}

/// Неизменяемое состояние секундомера.
@immutable
final class StopwatchSession {
  StopwatchSession({
    required this.elapsed,
    required this.isRunning,
    List<StopwatchLap> laps = const <StopwatchLap>[],
  }) : _laps = List<StopwatchLap>.unmodifiable(laps);

  /// Начальное обнулённое состояние секундомера.
  static final StopwatchSession initial = StopwatchSession(
    elapsed: Duration.zero,
    isRunning: false,
  );

  /// Прошедшее время.
  final Duration elapsed;

  /// Признак запущенного секундомера.
  final bool isRunning;

  final List<StopwatchLap> _laps;

  /// Неизменяемый список зафиксированных кругов.
  List<StopwatchLap> get laps => _laps;

  /// Признак наличия активного времени для показа в свёрнутой пилюле.
  bool get hasElapsed => elapsed > Duration.zero;

  StopwatchSession copyWith({
    Duration? elapsed,
    bool? isRunning,
    List<StopwatchLap>? laps,
  }) {
    return StopwatchSession(
      elapsed: elapsed ?? this.elapsed,
      isRunning: isRunning ?? this.isRunning,
      laps: laps ?? _laps,
    );
  }
}

