import 'package:meta/meta.dart';

/// Отдельная ячейка дня в календарной сетке месяца.
@immutable
final class CalendarDayCell {
  const CalendarDayCell({
    required this.date,
    required this.isCurrentMonth,
    required this.isToday,
    required this.isWeekend,
  });

  /// Дата ячейки.
  final DateTime date;

  /// Принадлежит ли день отображаемому месяцу.
  final bool isCurrentMonth;

  /// Совпадает ли день с сегодняшним.
  final bool isToday;

  /// Является ли день выходным (суббота или воскресенье).
  final bool isWeekend;
}

/// Неизменяемая модель сетки одного календарного месяца.
@immutable
final class CalendarMonth {
  CalendarMonth._({
    required this.year,
    required this.month,
    required List<CalendarDayCell> cells,
  }) : _cells = List<CalendarDayCell>.unmodifiable(cells);

  /// Создаёт валидированную модель месяца (`month` от 1 до 12).
  factory CalendarMonth.validated({
    required int year,
    required int month,
    required List<CalendarDayCell> cells,
  }) {
    if (month < 1 || month > 12) {
      throw RangeError.range(month, 1, 12, 'month');
    }
    return CalendarMonth._(
      year: year,
      month: month,
      cells: cells,
    );
  }

  /// Год.
  final int year;

  /// Номер месяца (1..12).
  final int month;

  final List<CalendarDayCell> _cells;

  /// 42 ячейки календарной сетки (6 недель, начиная с понедельника).
  List<CalendarDayCell> get cells => _cells;
}
