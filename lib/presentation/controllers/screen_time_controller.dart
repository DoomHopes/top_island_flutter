import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/duration_formatter.dart';
import '../../domain/entities/app_usage_summary.dart';
import '../../domain/repositories/screen_time_repository.dart';
import '../../domain/usecases/aggregate_daily_usage_usecase.dart';

/// Контроллер фонового учёта экранного времени и сводки дня.
final class ScreenTimeController extends ChangeNotifier {
  ScreenTimeController({
    required this._repository,
    this._aggregateUseCase = const AggregateDailyUsageUseCase(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _activeDateKey = DurationFormatter.formatDateKey(_clock());
    _summary = DailyUsageSummary.empty(_activeDateKey);
  }

  final ScreenTimeRepository _repository;
  final AggregateDailyUsageUseCase _aggregateUseCase;
  final DateTime Function() _clock;

  final Map<String, int> _secondsByProcess = <String, int>{};
  late String _activeDateKey;
  late DailyUsageSummary _summary;

  Timer? _tickTimer;
  int _ticksSinceLastSave = 0;
  bool _isSampling = false;
  bool _disposed = false;

  /// Текущая сводка экранного времени за сегодня.
  DailyUsageSummary get summary => _summary;

  /// Загружает сохранённую статистику за сегодня и запускает фоновый учёт.
  Future<void> start() async {
    _activeDateKey = DurationFormatter.formatDateKey(_clock());
    final loaded = await _repository.loadDailySeconds(_activeDateKey);
    final data = loaded.valueOrNull;
    if (data != null && !_disposed) {
      _secondsByProcess
        ..clear()
        ..addAll(data);
      _recomputeSummary();
      notifyListeners();
    }

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_sampleActiveApp()),
    );
  }

  /// Очищает накопленную статистику за сегодняшний день.
  Future<void> resetToday() async {
    _secondsByProcess.clear();
    _recomputeSummary();
    notifyListeners();
    await _repository.saveDailySeconds(_activeDateKey, _secondsByProcess);
  }

  Future<void> _sampleActiveApp() async {
    if (_isSampling || _disposed) return;
    _isSampling = true;
    try {
      final todayKey = DurationFormatter.formatDateKey(_clock());
      if (todayKey != _activeDateKey) {
        // При переходе через полночь сохраняем прошлый день и начинаем новый.
        await _repository.saveDailySeconds(_activeDateKey, _secondsByProcess);
        _activeDateKey = todayKey;
        _secondsByProcess.clear();
        _recomputeSummary();
        notifyListeners();
      }

      final result = await _repository.getActiveApp();
      final snapshot = result.valueOrNull;
      if (snapshot != null && snapshot.processName.isNotEmpty && !_disposed) {
        final key = snapshot.processName;
        _secondsByProcess[key] = (_secondsByProcess[key] ?? 0) + 1;
        _recomputeSummary();
        notifyListeners();
      }

      _ticksSinceLastSave += 1;
      if (_ticksSinceLastSave >= 15) {
        _ticksSinceLastSave = 0;
        await _repository.saveDailySeconds(_activeDateKey, _secondsByProcess);
      }
    } finally {
      _isSampling = false;
    }
  }

  void _recomputeSummary() {
    _summary = _aggregateUseCase.execute(
      dateKey: _activeDateKey,
      secondsByProcess: _secondsByProcess,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _tickTimer?.cancel();
    unawaited(_repository.saveDailySeconds(_activeDateKey, _secondsByProcess));
    super.dispose();
  }
}
