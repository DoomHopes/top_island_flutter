import 'package:meta/meta.dart';

/// Неизменяемый снимок загрузки процессора, оперативной памяти и видеокарты.
@immutable
final class SystemMetrics {
  const SystemMetrics._({
    required this.cpuPercent,
    required this.ramPercent,
    required this.ramUsedGb,
    required this.ramTotalGb,
    this.gpuPercent,
  });

  /// Создаёт валидированный снимок системной нагрузки (`0..100%`).
  factory SystemMetrics.validated({
    required double cpuPercent,
    required double ramPercent,
    required double ramUsedGb,
    required double ramTotalGb,
    double? gpuPercent,
  }) {
    return SystemMetrics._(
      cpuPercent: cpuPercent.clamp(0.0, 100.0),
      ramPercent: ramPercent.clamp(0.0, 100.0),
      ramUsedGb: ramUsedGb < 0 ? 0 : ramUsedGb,
      ramTotalGb: ramTotalGb < 0 ? 0 : ramTotalGb,
      gpuPercent: gpuPercent?.clamp(0.0, 100.0),
    );
  }

  /// Начальные нулевые показатели до первого опроса.
  static const SystemMetrics empty = SystemMetrics._(
    cpuPercent: 0,
    ramPercent: 0,
    ramUsedGb: 0,
    ramTotalGb: 0,
  );

  /// Загрузка процессора в процентах (`0..100`).
  final double cpuPercent;

  /// Загрузка оперативной памяти в процентах (`0..100`).
  final double ramPercent;

  /// Занятый объём ОЗУ в гигабайтах.
  final double ramUsedGb;

  /// Полный объём ОЗУ в гигабайтах.
  final double ramTotalGb;

  /// Загрузка видеокарты в процентах (`0..100`), либо `null`, если недоступно.
  final double? gpuPercent;
}

