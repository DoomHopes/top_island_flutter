import '../../domain/entities/system_metrics.dart';

/// DTO преобразования ответа `getSystemMetrics` в сущность [SystemMetrics].
abstract final class SystemMetricsDto {
  /// Безопасно парсит карту метрик из нативного канала.
  static SystemMetrics fromChannelMap(Map<Object?, Object?>? map) {
    if (map == null) {
      return SystemMetrics.empty;
    }

    final cpu = _parseDouble(map['cpuPercent']) ?? 0.0;
    final ram = _parseDouble(map['ramPercent']) ?? 0.0;
    final ramUsed = _parseDouble(map['ramUsedGb']) ?? 0.0;
    final ramTotal = _parseDouble(map['ramTotalGb']) ?? 0.0;
    final gpu = _parseDouble(map['gpuPercent']);

    return SystemMetrics.validated(
      cpuPercent: cpu,
      ramPercent: ram,
      ramUsedGb: ramUsed,
      ramTotalGb: ramTotal,
      gpuPercent: gpu,
    );
  }

  static double? _parseDouble(Object? value) {
    if (value is num && value.isFinite) {
      return value.toDouble();
    }
    return null;
  }
}

