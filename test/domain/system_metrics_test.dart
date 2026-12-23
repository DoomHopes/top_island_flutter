import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/data/models/system_metrics_dto.dart';
import 'package:top_island_flutter/domain/entities/system_metrics.dart';

void main() {
  group('SystemMetrics и SystemMetricsDto', () {
    test('валидирует и ограничивает проценты диапазоном 0..100', () {
      final m = SystemMetrics.validated(
        cpuPercent: 142.5,
        ramPercent: -5.0,
        ramUsedGb: -1.2,
        ramTotalGb: 32.0,
        gpuPercent: 105.0,
      );

      expect(m.cpuPercent, 100.0);
      expect(m.ramPercent, 0.0);
      expect(m.ramUsedGb, 0.0);
      expect(m.ramTotalGb, 32.0);
      expect(m.gpuPercent, 100.0);
    });

    test('DTO парсит CPU, RAM и GPU, а при отсутствии GPU оставляет null', () {
      final full = SystemMetricsDto.fromChannelMap(<Object?, Object?>{
        'cpuPercent': 34.6,
        'ramPercent': 61.0,
        'ramUsedGb': 19.5,
        'ramTotalGb': 32.0,
        'gpuPercent': 48.2,
      });
      expect(full.cpuPercent, closeTo(34.6, 0.001));
      expect(full.ramPercent, closeTo(61.0, 0.001));
      expect(full.ramUsedGb, closeTo(19.5, 0.001));
      expect(full.gpuPercent, closeTo(48.2, 0.001));

      final noGpu = SystemMetricsDto.fromChannelMap(<Object?, Object?>{
        'cpuPercent': 12.0,
        'ramPercent': 40.0,
        'ramUsedGb': 6.4,
        'ramTotalGb': 16.0,
      });
      expect(noGpu.gpuPercent, isNull);
    });
  });
}

