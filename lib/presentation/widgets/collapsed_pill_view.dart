import 'package:material_ui/material_ui.dart';

import '../../core/utils/duration_formatter.dart';
import '../../domain/entities/media_track.dart';
import '../../domain/entities/stopwatch_session.dart';
import '../../domain/entities/timer_session.dart';
import '../theme/island_theme_presets.dart';

/// Компактное отображение свёрнутой пилюли острова.
class CollapsedPillView extends StatelessWidget {
  const CollapsedPillView({
    super.key,
    required this.palette,
    required this.now,
    required this.use24HourClock,
    required this.doNotDisturb,
    required this.track,
    required this.timerSession,
    required this.stopwatchSession,
    required this.unreadMessengersCount,
  });

  final IslandPalette palette;
  final DateTime now;
  final bool use24HourClock;
  final bool doNotDisturb;
  final MediaTrack track;
  final TimerSession timerSession;
  final StopwatchSession stopwatchSession;
  final int unreadMessengersCount;

  @override
  Widget build(BuildContext context) {
    final isPlayingTrack = track.hasTrack && track.isPlaying;
    final hasActiveCounter = timerSession.isActive ||
        stopwatchSession.isRunning ||
        stopwatchSession.hasElapsed;

    // Если ничего не проигрывается — показываем только время (или таймер + время).
    if (!isPlayingTrack) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Center(
          child: _RightClockCluster(
            palette: palette,
            now: now,
            use24HourClock: use24HourClock,
            timerSession: timerSession,
            stopwatchSession: stopwatchSession,
            centeredCompact: !hasActiveCounter,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          _LeftStatusCluster(
            palette: palette,
            track: track,
            doNotDisturb: doNotDisturb,
            unreadMessengersCount: unreadMessengersCount,
          ),
          const SizedBox(width: 8),
          _RightClockCluster(
            palette: palette,
            now: now,
            use24HourClock: use24HourClock,
            timerSession: timerSession,
            stopwatchSession: stopwatchSession,
          ),
        ],
      ),
    );
  }
}

class _LeftStatusCluster extends StatelessWidget {
  const _LeftStatusCluster({
    required this.palette,
    required this.track,
    required this.doNotDisturb,
    required this.unreadMessengersCount,
  });

  final IslandPalette palette;
  final MediaTrack track;
  final bool doNotDisturb;
  final int unreadMessengersCount;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (track.hasTrack) ...<Widget>[
            _MiniArtwork(palette: palette, track: track),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ] else ...<Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: doNotDisturb ? palette.warning : palette.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Top Island',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (doNotDisturb) ...<Widget>[
            const SizedBox(width: 6),
            Icon(
              Icons.do_not_disturb_on_rounded,
              size: 14,
              color: palette.warning,
            ),
          ],
          if (!doNotDisturb && unreadMessengersCount > 0) ...<Widget>[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: palette.accent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$unreadMessengersCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniArtwork extends StatelessWidget {
  const _MiniArtwork({
    required this.palette,
    required this.track,
  });

  final IslandPalette palette;
  final MediaTrack track;

  @override
  Widget build(BuildContext context) {
    final bytes = track.thumbnailBytes;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 22,
        height: 22,
        child: bytes != null
            ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
            : ColoredBox(
                color: palette.accent.withValues(alpha: 0.25),
                child: Icon(
                  track.isPlaying
                      ? Icons.graphic_eq_rounded
                      : Icons.music_note_rounded,
                  size: 14,
                  color: palette.accent,
                ),
              ),
      ),
    );
  }
}

class _RightClockCluster extends StatelessWidget {
  const _RightClockCluster({
    required this.palette,
    required this.now,
    required this.use24HourClock,
    required this.timerSession,
    required this.stopwatchSession,
    this.centeredCompact = false,
  });

  final IslandPalette palette;
  final DateTime now;
  final bool use24HourClock;
  final TimerSession timerSession;
  final StopwatchSession stopwatchSession;
  final bool centeredCompact;

  @override
  Widget build(BuildContext context) {
    final activeChip = _resolveActiveCounterLabel();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (activeChip != null) ...<Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              activeChip,
              style: TextStyle(
                color: palette.accent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          _formatTime(now, use24HourClock),
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: centeredCompact ? 13.5 : 13,
            fontWeight: FontWeight.w700,
            letterSpacing: centeredCompact ? 0.3 : 0,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  String? _resolveActiveCounterLabel() {
    if (timerSession.isActive) {
      return DurationFormatter.formatClock(timerSession.remainingDuration);
    }
    if (stopwatchSession.isRunning || stopwatchSession.hasElapsed) {
      return DurationFormatter.formatStopwatch(stopwatchSession.elapsed);
    }
    return null;
  }

  static String _formatTime(DateTime date, bool use24h) {
    final mm = date.minute.toString().padLeft(2, '0');
    if (use24h) {
      final hh = date.hour.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    final period = date.hour >= 12 ? 'PM' : 'AM';
    final h12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
    return '$h12:$mm $period';
  }
}
