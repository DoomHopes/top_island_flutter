import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/calendar_month.dart';
import '../../theme/island_theme_presets.dart';

/// Вкладка простого локального календаря (без интеграции с Google Календарём).
class CalendarTab extends StatelessWidget {
  const CalendarTab({
    super.key,
    required this.palette,
    required this.month,
    required this.isCurrentMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onGoToToday,
  });

  static const List<String> _monthNames = <String>[
    'Январь',
    'Февраль',
    'Март',
    'Апрель',
    'Май',
    'Июнь',
    'Июль',
    'Август',
    'Сентябрь',
    'Октябрь',
    'Ноябрь',
    'Декабрь',
  ];

  static const List<String> _weekdayLabels = <String>[
    'Пн',
    'Вт',
    'Ср',
    'Чт',
    'Пт',
    'Сб',
    'Вс',
  ];

  final IslandPalette palette;
  final CalendarMonth month;
  final bool isCurrentMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onGoToToday;

  @override
  Widget build(BuildContext context) {
    final title = '${_monthNames[month.month - 1]} ${month.year}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: <Widget>[
          _CalendarHeader(
            palette: palette,
            title: title,
            showTodayButton: !isCurrentMonth,
            onPreviousMonth: onPreviousMonth,
            onNextMonth: onNextMonth,
            onGoToToday: onGoToToday,
          ),
          const SizedBox(height: 8),
          Row(
            children: List<Widget>.generate(
              7,
              (index) => Expanded(
                child: Center(
                  child: Text(
                    _weekdayLabels[index],
                    style: TextStyle(
                      color: index >= 5 ? palette.accent : palette.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Column(
              children: List<Widget>.generate(6, (weekIndex) {
                return Expanded(
                  child: Row(
                    children: List<Widget>.generate(7, (dayIndex) {
                      final cell = month.cells[weekIndex * 7 + dayIndex];
                      return Expanded(
                        child: _CalendarDayTile(
                          palette: palette,
                          cell: cell,
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.palette,
    required this.title,
    required this.showTodayButton,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onGoToToday,
  });

  final IslandPalette palette;
  final String title;
  final bool showTodayButton;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onGoToToday;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(
          title,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        if (showTodayButton) ...<Widget>[
          TextButton(
            onPressed: onGoToToday,
            style: TextButton.styleFrom(
              foregroundColor: palette.accent,
              minimumSize: const Size(0, 26),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text('Сегодня', style: TextStyle(fontSize: 11)),
          ),
          const SizedBox(width: 4),
        ],
        _CalendarNavButton(
          palette: palette,
          icon: Icons.chevron_left_rounded,
          onPressed: onPreviousMonth,
        ),
        const SizedBox(width: 4),
        _CalendarNavButton(
          palette: palette,
          icon: Icons.chevron_right_rounded,
          onPressed: onNextMonth,
        ),
      ],
    );
  }
}

class _CalendarNavButton extends StatelessWidget {
  const _CalendarNavButton({
    required this.palette,
    required this.icon,
    required this.onPressed,
  });

  final IslandPalette palette;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.background.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 26,
          height: 26,
          child: Icon(icon, size: 16, color: palette.textPrimary),
        ),
      ),
    );
  }
}

class _CalendarDayTile extends StatelessWidget {
  const _CalendarDayTile({
    required this.palette,
    required this.cell,
  });

  final IslandPalette palette;
  final CalendarDayCell cell;

  @override
  Widget build(BuildContext context) {
    final textColor = cell.isToday
        ? Colors.white
        : !cell.isCurrentMonth
            ? palette.textMuted.withValues(alpha: 0.45)
            : cell.isWeekend
                ? palette.accent
                : palette.textPrimary;

    return Center(
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: cell.isToday
            ? BoxDecoration(
                color: palette.accent,
                shape: BoxShape.circle,
              )
            : null,
        child: Text(
          '${cell.date.day}',
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: cell.isToday ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
