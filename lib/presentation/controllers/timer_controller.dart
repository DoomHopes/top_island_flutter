import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/timer_session.dart';

/// Контроллер таймера обратного отсчёта.
final class TimerController extends ChangeNotifier {
  TimerController({this._onTimerFinished});

  final VoidCallback? _onTimerFinished;
  TimerSession _session = TimerSession.initial;
  Timer? _tickTimer;

  /// Текущее состояние таймера.
  TimerSession get session => _session;

  /// Устанавливает заданную длительность и сбрасывает таймер в режим ожидания.
  void setDuration(Duration duration) {
    _tickTimer?.cancel();
    _tickTimer = null;
    _session = TimerSession.validated(
      totalDuration: duration,
      remainingDuration: duration,
      status: const TimerIdle(),
    );
    notifyListeners();
  }

  /// Изменяет установленную длительность на дельту (в режиме ожидания/завершения).
  void adjustDuration(Duration delta) {
    if (_session.status is TimerRunning) return;
    final next = _session.totalDuration + delta;
    setDuration(next.isNegative ? Duration.zero : next);
  }

  /// Запускает или возобновляет таймер.
  void startOrResume() {
    if (_session.status is TimerRunning) return;
    final remaining = _session.remainingDuration > Duration.zero
        ? _session.remainingDuration
        : _session.totalDuration;
    if (remaining <= Duration.zero) return;

    _session = _session.copyWith(
      remainingDuration: remaining,
      status: const TimerRunning(),
    );
    notifyListeners();

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  /// Ставит таймер на паузу.
  void pause() {
    if (_session.status is! TimerRunning) return;
    _tickTimer?.cancel();
    _tickTimer = null;
    _session = _session.copyWith(status: const TimerPaused());
    notifyListeners();
  }

  /// Переключает между запуском и паузой.
  void toggleStartPause() {
    if (_session.status is TimerRunning) {
      pause();
    } else {
      startOrResume();
    }
  }

  /// Сбрасывает таймер к исходной заданной длительности.
  void reset() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _session = _session.copyWith(
      remainingDuration: _session.totalDuration,
      status: const TimerIdle(),
    );
    notifyListeners();
  }

  void _onTick() {
    final nextRemaining =
        _session.remainingDuration - const Duration(seconds: 1);
    if (nextRemaining <= Duration.zero) {
      _tickTimer?.cancel();
      _tickTimer = null;
      _session = _session.copyWith(
        remainingDuration: Duration.zero,
        status: const TimerFinished(),
      );
      notifyListeners();
      _onTimerFinished?.call();
      return;
    }

    _session = _session.copyWith(remainingDuration: nextRemaining);
    notifyListeners();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }
}
