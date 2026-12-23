import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/domain/usecases/aggregate_daily_usage_usecase.dart';

void main() {
  const useCase = AggregateDailyUsageUseCase();

  group('AggregateDailyUsageUseCase', () {
    test('сортирует приложения по убыванию и рассчитывает доли', () {
      final summary = useCase.execute(
        dateKey: '2026-12-23',
        secondsByProcess: const <String, int>{
          'telegram': 300,
          'code': 900,
          'chrome': 600,
          'empty': 0,
        },
      );

      expect(summary.totalDuration, const Duration(seconds: 1800));
      expect(summary.entries.length, 3);
      expect(summary.entries[0].displayName, 'VS Code');
      expect(summary.entries[0].share, closeTo(0.5, 0.0001));
      expect(summary.entries[1].displayName, 'Google Chrome');
      expect(summary.entries[2].displayName, 'Telegram');
    });

    test('возвращает пустую сводку для пустых данных', () {
      final summary = useCase.execute(
        dateKey: '2026-12-23',
        secondsByProcess: const <String, int>{},
      );

      expect(summary.totalDuration, Duration.zero);
      expect(summary.entries, isEmpty);
    });
  });
}

