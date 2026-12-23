import 'package:material_ui/material_ui.dart';

import '../../../core/utils/duration_formatter.dart';
import '../../../domain/entities/app_usage_summary.dart';
import '../../theme/island_theme_presets.dart';

/// Вкладка сводки дня: статистика экранного времени по приложениям.
class ScreenTimeTab extends StatelessWidget {
  const ScreenTimeTab({
    super.key,
    required this.palette,
    required this.summary,
    required this.onResetToday,
  });

  final IslandPalette palette;
  final DailyUsageSummary summary;
  final VoidCallback onResetToday;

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
          Row(
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Сводка за сегодня',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    DurationFormatter.formatHumanReadable(summary.totalDuration),
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: summary.entries.isEmpty ? null : onResetToday,
                style: TextButton.styleFrom(
                  foregroundColor: palette.textSecondary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 28),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 15),
                label: const Text('Сбросить', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: summary.entries.isEmpty
                ? Center(
                    child: Text(
                      'Статистика накапливается по мере работы в приложениях…',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.textMuted, fontSize: 12),
                    ),
                  )
                : ListView.separated(
                    itemCount: summary.entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _UsageEntryRow(
                        palette: palette,
                        entry: summary.entries[index],
                        rank: index,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _UsageEntryRow extends StatelessWidget {
  const _UsageEntryRow({
    required this.palette,
    required this.entry,
    required this.rank,
  });

  static const List<Color> _barColors = <Color>[
    Color(0xFF4F8CFF),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
  ];

  final IslandPalette palette;
  final AppUsageEntry entry;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final barColor = rank == 0
        ? palette.accent
        : _barColors[rank % _barColors.length];
    final percent = (entry.share * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                entry.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${DurationFormatter.formatHumanReadable(entry.duration)} · $percent%',
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 11,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: entry.share.clamp(0.02, 1.0),
            minHeight: 5,
            backgroundColor: palette.border,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}
