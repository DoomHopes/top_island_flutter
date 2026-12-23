import '../entities/calendar_month.dart';

/// Юзкейс генерации локальной календарной сетки месяца (6 недель, с понедельника).
final class BuildCalendarMonthUseCase {
  const BuildCalendarMonthUseCase();

  /// Строит 42 ячейки для месяца `month` года `year` относительно `today`.
  CalendarMonth execute({
    required int year,
    required int month,
    required DateTime today,
  }) {
    if (month < 1 || month > 12) {
      throw RangeError.range(month, 1, 12, 'month');
    }

    final firstOfMonth = DateTime(year, month, 1);
    // В Dart Monday == 1 .. Sunday == 7; смещение до понедельника первой недели.
    final leadingDays = firstOfMonth.weekday - DateTime.monday;
    final gridStart = firstOfMonth.subtract(Duration(days: leadingDays));

    final cells = <CalendarDayCell>[];
    for (var index = 0; index < 42; index++) {
      final date = DateTime(
        gridStart.year,
        gridStart.month,
        gridStart.day + index,
      );
      final isToday = date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
      final isWeekend =
          date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

      cells.add(
        CalendarDayCell(
          date: date,
          isCurrentMonth: date.month == month && date.year == year,
          isToday: isToday,
          isWeekend: isWeekend,
        ),
      );
    }

    return CalendarMonth.validated(
      year: year,
      month: month,
      cells: cells,
    );
  }
}
