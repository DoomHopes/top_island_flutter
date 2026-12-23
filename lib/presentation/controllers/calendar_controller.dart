import 'package:flutter/foundation.dart';

import '../../domain/entities/calendar_month.dart';
import '../../domain/usecases/build_calendar_month_usecase.dart';

/// Контроллер простого локального календаря (без облачных интеграций).
final class CalendarController extends ChangeNotifier {
  CalendarController({
    this._buildMonthUseCase = const BuildCalendarMonthUseCase(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    final now = _clock();
    _visibleYear = now.year;
    _visibleMonth = now.month;
    _rebuildMonth();
  }

  final BuildCalendarMonthUseCase _buildMonthUseCase;
  final DateTime Function() _clock;

  late int _visibleYear;
  late int _visibleMonth;
  late CalendarMonth _currentMonth;

  /// Отображаемая календарная сетка месяца.
  CalendarMonth get currentMonth => _currentMonth;

  /// Возвращает `true`, если отображается текущий календарный месяц.
  bool get isCurrentMonthVisible {
    final now = _clock();
    return _visibleYear == now.year && _visibleMonth == now.month;
  }

  /// Переходит к предыдущему месяцу.
  void previousMonth() {
    if (_visibleMonth == 1) {
      _visibleYear -= 1;
      _visibleMonth = 12;
    } else {
      _visibleMonth -= 1;
    }
    _rebuildMonth();
    notifyListeners();
  }

  /// Переходит к следующему месяцу.
  void nextMonth() {
    if (_visibleMonth == 12) {
      _visibleYear += 1;
      _visibleMonth = 1;
    } else {
      _visibleMonth += 1;
    }
    _rebuildMonth();
    notifyListeners();
  }

  /// Возвращает календарь на текущий месяц и обновляет отметку «Сегодня».
  void goToToday() {
    final now = _clock();
    _visibleYear = now.year;
    _visibleMonth = now.month;
    _rebuildMonth();
    notifyListeners();
  }

  void _rebuildMonth() {
    _currentMonth = _buildMonthUseCase.execute(
      year: _visibleYear,
      month: _visibleMonth,
      today: _clock(),
    );
  }
}
