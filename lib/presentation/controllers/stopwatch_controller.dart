import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/stopwatch_session.dart';

/// Контроллер секундомера с поддержкой фиксации кругов (`Laps`).
final class StopwatchController extends ChangeNotifier {
  final Stopwatch _nativeStopwatch = Stopwatch();
  Timer? _uiTimer;
  StopwatchSession _session = StopwatchSession.initial;

  /// Текущее неизменяемое состояние секундомера.
  StopwatchSession get session => _session;

  /// Запускает или ставит секундомер на паузу.
  void toggleStartPause() {
    if (_nativeStopwatch.isRunning) {
      pause();
    } else {
      start();
    }
  }

  /// Запускает секундомер.
  void start() {
    if (_nativeStopwatch.isRunning) return;
    _nativeStopwatch.start();
    _session = _session.copyWith(
      elapsed: _nativeStopwatch.elapsed,
      isRunning: true,
    );
    notifyListeners();

    _uiTimer?.cancel();
    _uiTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _session = _session.copyWith(
        elapsed: _nativeStopwatch.elapsed,
        isRunning: _nativeStopwatch.isRunning,
      );
      notifyListeners();
    });
  }

  /// Ставит секундомер на паузу.
  void pause() {
    if (!_nativeStopwatch.isRunning) return;
    _nativeStopwatch.stop();
    _uiTimer?.cancel();
    _uiTimer = null;
    _session = _session.copyWith(
      elapsed: _nativeStopwatch.elapsed,
      isRunning: false,
    );
    notifyListeners();
  }

  /// Фиксирует очередной круг.
  void recordLap() {
    final total = _nativeStopwatch.elapsed;
    if (total <= Duration.zero) return;

    final previousTotal =
        _session.laps.isEmpty ? Duration.zero : _session.laps.first.totalDuration;
    final lapDuration = total - previousTotal;
    final lap = StopwatchLap(
      index: _session.laps.length + 1,
      lapDuration: lapDuration.isNegative ? Duration.zero : lapDuration,
      totalDuration: total,
    );

    _session = _session.copyWith(
      elapsed: total,
      laps: <StopwatchLap>[lap, ..._session.laps],
    );
    notifyListeners();
  }

  /// Полностью сбрасывает секундомер и список кругов.
  void reset() {
    _nativeStopwatch.stop();
    _nativeStopwatch.reset();
    _uiTimer?.cancel();
    _uiTimer = null;
    _session = StopwatchSession.initial;
    notifyListeners();
  }

  @override
  void dispose() {
    _uiTimer?.cancel();
    super.dispose();
  }
}

