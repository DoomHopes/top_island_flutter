import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/system_metrics.dart';
import '../../domain/repositories/system_metrics_repository.dart';

/// Контроллер периодического опроса загрузки CPU, RAM и GPU (раз в 2 секунды).
final class SystemMetricsController extends ChangeNotifier {
  SystemMetricsController(this._repository);

  final SystemMetricsRepository _repository;
  SystemMetrics _metrics = SystemMetrics.empty;
  Timer? _pollTimer;
  bool _isPolling = false;
  bool _disposed = false;

  /// Актуальный снимок загрузки CPU, RAM и GPU.
  SystemMetrics get metrics => _metrics;

  /// Запускает фоновый опрос системных метрик.
  void startPolling() {
    if (_pollTimer != null) return;
    unawaited(refresh());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(refresh()),
    );
  }

  /// Выполняет один цикл обновления метрик.
  Future<void> refresh() async {
    if (_isPolling || _disposed) return;
    _isPolling = true;
    try {
      final result = await _repository.getCurrentMetrics();
      final next = result.valueOrNull;
      if (!_disposed && next != null) {
        _metrics = next;
        notifyListeners();
      }
    } finally {
      _isPolling = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }
}

