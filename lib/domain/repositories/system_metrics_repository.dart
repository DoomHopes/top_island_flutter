import '../../core/result/result.dart';
import '../entities/system_metrics.dart';

/// Контракт получения системных метрик загрузки CPU, RAM и GPU.
abstract interface class SystemMetricsRepository {
  /// Запрашивает актуальный снимок загрузки CPU, RAM и GPU.
  Future<Result<SystemMetrics>> getCurrentMetrics();
}

