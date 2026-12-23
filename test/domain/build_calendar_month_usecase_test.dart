import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/domain/usecases/build_calendar_month_usecase.dart';

void main() {
  const useCase = BuildCalendarMonthUseCase();

  group('BuildCalendarMonthUseCase', () {
    test('строит ровно 42 ячейки с понедельника и помечает сегодня', () {
      final today = DateTime(2026, 12, 23);
      final month = useCase.execute(year: 2026, month: 12, today: today);

      expect(month.cells.length, 42);
      expect(month.cells.first.date.weekday, DateTime.monday);

      final todayCells = month.cells.where((c) => c.isToday).toList();
      expect(todayCells.length, 1);
      expect(todayCells.first.date, DateTime(2026, 12, 23));
      expect(todayCells.first.isCurrentMonth, isTrue);
    });

    test('корректно обрабатывает високосный февраль (29 дней)', () {
      final month = useCase.execute(
        year: 2024,
        month: 2,
        today: DateTime(2024, 2, 10),
      );
      final febDays = month.cells.where((c) => c.isCurrentMonth).toList();
      expect(febDays.length, 29);
      expect(febDays.last.date.day, 29);
    });

    test('выбрасывает ArgumentError при некорректном месяце', () {
      expect(
        () => useCase.execute(year: 2026, month: 13, today: DateTime(2026, 1, 1)),
        throwsArgumentError,
      );
    });
  });
}

