import 'package:material_ui/material_ui.dart';

import '../../../core/utils/duration_formatter.dart';
import '../../../domain/entities/stopwatch_session.dart';
import '../../../domain/entities/timer_session.dart';
import '../../theme/island_theme_presets.dart';

/// Вкладка таймера обратного отсчёта и секундомера с переключением режимов.
class TimerStopwatchTab extends StatelessWidget {
  const TimerStopwatchTab({
    super.key,
    required this.palette,
    required this.isStopwatchMode,
    required this.onModeChanged,
    required this.timerSession,
    required this.onSetTimerPreset,
    required this.onAdjustTimer,
    required this.onToggleTimer,
    required this.onResetTimer,
    required this.stopwatchSession,
    required this.onToggleStopwatch,
    required this.onLapStopwatch,
    required this.onResetStopwatch,
  });

  final IslandPalette palette;
  final bool isStopwatchMode;
  final ValueChanged<bool> onModeChanged;
  final TimerSession timerSession;
  final ValueChanged<Duration> onSetTimerPreset;
  final ValueChanged<Duration> onAdjustTimer;
  final VoidCallback onToggleTimer;
  final VoidCallback onResetTimer;
  final StopwatchSession stopwatchSession;
  final VoidCallback onToggleStopwatch;
  final VoidCallback onLapStopwatch;
  final VoidCallback onResetStopwatch;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: <Widget>[
          _ModeSegmentedSwitch(
            palette: palette,
            isStopwatchMode: isStopwatchMode,
            onModeChanged: onModeChanged,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: isStopwatchMode
                ? _StopwatchPanel(
                    palette: palette,
                    session: stopwatchSession,
                    onToggle: onToggleStopwatch,
                    onLap: onLapStopwatch,
                    onReset: onResetStopwatch,
                  )
                : _TimerPanel(
                    palette: palette,
                    session: timerSession,
                    onSetPreset: onSetTimerPreset,
                    onAdjust: onAdjustTimer,
                    onToggle: onToggleTimer,
                    onReset: onResetTimer,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ModeSegmentedSwitch extends StatelessWidget {
  const _ModeSegmentedSwitch({
    required this.palette,
    required this.isStopwatchMode,
    required this.onModeChanged,
  });

  final IslandPalette palette;
  final bool isStopwatchMode;
  final ValueChanged<bool> onModeChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.background.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _SegmentItem(
              palette: palette,
              label: 'Таймер',
              selected: !isStopwatchMode,
              onTap: () => onModeChanged(false),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              palette: palette,
              label: 'Секундомер',
              selected: isStopwatchMode,
              onTap: () => onModeChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IslandPalette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : palette.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _TimerPanel extends StatelessWidget {
  const _TimerPanel({
    required this.palette,
    required this.session,
    required this.onSetPreset,
    required this.onAdjust,
    required this.onToggle,
    required this.onReset,
  });

  static const List<int> _presetMinutes = <int>[1, 5, 10, 15, 25];

  final IslandPalette palette;
  final TimerSession session;
  final ValueChanged<Duration> onSetPreset;
  final ValueChanged<Duration> onAdjust;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final isRunning = session.status is TimerRunning;
    final isFinished = session.status is TimerFinished;

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Column(
          children: <Widget>[
            Text(
              DurationFormatter.formatClock(
                session.remainingDuration,
                forceHours: true,
              ),
              style: TextStyle(
                color: isFinished ? palette.success : palette.textPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w800,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: session.progress,
                minHeight: 4,
                backgroundColor: palette.border,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isFinished ? palette.success : palette.accent,
                ),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          children: <Widget>[
            for (final minutes in _presetMinutes)
              _PresetChip(
                palette: palette,
                label: '$minutes м',
                onTap: () => onSetPreset(Duration(minutes: minutes)),
              ),
            _PresetChip(
              palette: palette,
              label: '+1 м',
              onTap: () => onAdjust(const Duration(minutes: 1)),
            ),
            _PresetChip(
              palette: palette,
              label: '+15 с',
              onTap: () => onAdjust(const Duration(seconds: 15)),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _ActionPillButton(
              palette: palette,
              icon: isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
              label: isRunning ? 'Пауза' : 'Старт',
              primary: true,
              onPressed: onToggle,
            ),
            const SizedBox(width: 10),
            _ActionPillButton(
              palette: palette,
              icon: Icons.refresh_rounded,
              label: 'Сброс',
              onPressed: onReset,
            ),
          ],
        ),
      ],
    );
  }
}

class _StopwatchPanel extends StatelessWidget {
  const _StopwatchPanel({
    required this.palette,
    required this.session,
    required this.onToggle,
    required this.onLap,
    required this.onReset,
  });

  final IslandPalette palette;
  final StopwatchSession session;
  final VoidCallback onToggle;
  final VoidCallback onLap;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          DurationFormatter.formatStopwatch(session.elapsed),
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 34,
            fontWeight: FontWeight.w800,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            _ActionPillButton(
              palette: palette,
              icon: session.isRunning
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              label: session.isRunning ? 'Пауза' : 'Старт',
              primary: true,
              onPressed: onToggle,
            ),
            const SizedBox(width: 8),
            _ActionPillButton(
              palette: palette,
              icon: Icons.flag_rounded,
              label: 'Круг',
              onPressed: onLap,
            ),
            const SizedBox(width: 8),
            _ActionPillButton(
              palette: palette,
              icon: Icons.refresh_rounded,
              label: 'Сброс',
              onPressed: onReset,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: session.laps.isEmpty
              ? Center(
                  child: Text(
                    'Нажмите «Круг» для фиксации интервалов',
                    style: TextStyle(color: palette.textMuted, fontSize: 11),
                  ),
                )
              : ListView.separated(
                  itemCount: session.laps.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 6, color: palette.border),
                  itemBuilder: (context, index) {
                    final lap = session.laps[index];
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'Круг ${lap.index}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          '+${DurationFormatter.formatStopwatch(lap.lapDuration)}',
                          style: TextStyle(
                            color: palette.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          DurationFormatter.formatStopwatch(lap.totalDuration),
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.palette,
    required this.label,
    required this.onTap,
  });

  final IslandPalette palette;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.background.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          child: Text(
            label,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({
    required this.palette,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final IslandPalette palette;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary
          ? palette.accent
          : palette.background.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 16,
                color: primary ? Colors.white : palette.textPrimary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: primary ? Colors.white : palette.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
