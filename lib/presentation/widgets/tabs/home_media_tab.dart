import 'package:material_ui/material_ui.dart';

import '../../../core/utils/duration_formatter.dart';
import '../../../domain/entities/media_track.dart';
import '../../../domain/entities/messenger_alert.dart';
import '../../theme/island_theme_presets.dart';

/// Главная вкладка острова: часы, дата, медиаплеер и статус мессенджеров.
class HomeMediaTab extends StatelessWidget {
  const HomeMediaTab({
    super.key,
    required this.palette,
    required this.now,
    required this.use24HourClock,
    required this.track,
    required this.messengerWindows,
    required this.useSystemUnreadCounts,
    required this.telegramUnreadCount,
    required this.discordUnreadCount,
    required this.onCommand,
    required this.onOpenMessenger,
  });

  final IslandPalette palette;
  final DateTime now;
  final bool use24HourClock;
  final MediaTrack track;
  final List<MessengerWindowState> messengerWindows;
  final bool useSystemUnreadCounts;
  final int telegramUnreadCount;
  final int discordUnreadCount;
  final ValueChanged<MediaCommand> onCommand;
  final void Function(MessengerKind kind, int? hwnd) onOpenMessenger;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ClockHeaderCard(
            palette: palette,
            now: now,
            use24HourClock: use24HourClock,
          ),
          const SizedBox(height: 10),
          _MediaPlayerCard(
            palette: palette,
            track: track,
            onCommand: onCommand,
          ),
          const SizedBox(height: 10),
          _MessengerQuickStrip(
            palette: palette,
            windows: messengerWindows,
            useSystemUnreadCounts: useSystemUnreadCounts,
            telegramUnreadCount: telegramUnreadCount,
            discordUnreadCount: discordUnreadCount,
            onOpenMessenger: onOpenMessenger,
          ),
        ],
      ),
    );
  }
}

class _ClockHeaderCard extends StatelessWidget {
  const _ClockHeaderCard({
    required this.palette,
    required this.now,
    required this.use24HourClock,
  });

  static const List<String> _weekdays = <String>[
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];

  static const List<String> _monthsGenitive = <String>[
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];

  final IslandPalette palette;
  final DateTime now;
  final bool use24HourClock;

  @override
  Widget build(BuildContext context) {
    final weekday = _weekdays[now.weekday - 1];
    final month = _monthsGenitive[now.month - 1];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                weekday,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${now.day} $month ${now.year}',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Text(
            _formatFullTime(now, use24HourClock),
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatFullTime(DateTime date, bool use24h) {
    final mm = date.minute.toString().padLeft(2, '0');
    final ss = date.second.toString().padLeft(2, '0');
    if (use24h) {
      final hh = date.hour.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    final h12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
    return '$h12:$mm:$ss';
  }
}

class _MediaPlayerCard extends StatelessWidget {
  const _MediaPlayerCard({
    required this.palette,
    required this.track,
    required this.onCommand,
  });

  final IslandPalette palette;
  final MediaTrack track;
  final ValueChanged<MediaCommand> onCommand;

  @override
  Widget build(BuildContext context) {
    final bytes = track.thumbnailBytes;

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
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: bytes != null
                      ? Image.memory(
                          bytes,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        )
                      : ColoredBox(
                          color: palette.accent.withValues(alpha: 0.18),
                          child: Icon(
                            Icons.music_note_rounded,
                            color: palette.accent,
                            size: 26,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      track.hasTrack ? track.title : 'Медиа не воспроизводится',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.hasTrack
                          ? (track.artist.isNotEmpty
                              ? track.artist
                              : track.album)
                          : 'Запустите Spotify, Яндекс Музыку или браузер',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _MediaControlButton(
                palette: palette,
                icon: Icons.skip_previous_rounded,
                onPressed: () => onCommand(MediaCommand.previous),
              ),
              _MediaControlButton(
                palette: palette,
                icon: track.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                highlighted: true,
                onPressed: () => onCommand(MediaCommand.playPause),
              ),
              _MediaControlButton(
                palette: palette,
                icon: Icons.skip_next_rounded,
                onPressed: () => onCommand(MediaCommand.next),
              ),
            ],
          ),
          if (track.hasTrack && track.duration > Duration.zero) ...<Widget>[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: track.progress,
                minHeight: 4,
                backgroundColor: palette.border,
                valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  DurationFormatter.formatClock(track.position),
                  style: TextStyle(color: palette.textMuted, fontSize: 10),
                ),
                Text(
                  DurationFormatter.formatClock(track.duration),
                  style: TextStyle(color: palette.textMuted, fontSize: 10),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MediaControlButton extends StatelessWidget {
  const _MediaControlButton({
    required this.palette,
    required this.icon,
    required this.onPressed,
    this.highlighted = false,
  });

  final IslandPalette palette;
  final IconData icon;
  final VoidCallback onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Material(
        color: highlighted ? palette.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(
              icon,
              size: 18,
              color: highlighted ? Colors.white : palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessengerQuickStrip extends StatelessWidget {
  const _MessengerQuickStrip({
    required this.palette,
    required this.windows,
    required this.useSystemUnreadCounts,
    required this.telegramUnreadCount,
    required this.discordUnreadCount,
    required this.onOpenMessenger,
  });

  final IslandPalette palette;
  final List<MessengerWindowState> windows;
  final bool useSystemUnreadCounts;
  final int telegramUnreadCount;
  final int discordUnreadCount;
  final void Function(MessengerKind kind, int? hwnd) onOpenMessenger;

  @override
  Widget build(BuildContext context) {
    final telegram = _firstByKind(MessengerKind.telegram);
    final discord = _firstByKind(MessengerKind.discord);

    return Row(
      children: <Widget>[
        Expanded(
          child: _MessengerStatusPill(
            palette: palette,
            label: 'Telegram',
            color: const Color(0xFF2AABEE),
            icon: Icons.send_rounded,
            state: telegram,
            unreadOverride: useSystemUnreadCounts ? telegramUnreadCount : null,
            onTap: () => onOpenMessenger(
              MessengerKind.telegram,
              telegram?.hwnd,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MessengerStatusPill(
            palette: palette,
            label: 'Discord',
            color: const Color(0xFF5865F2),
            icon: Icons.forum_rounded,
            state: discord,
            unreadOverride: useSystemUnreadCounts ? discordUnreadCount : null,
            onTap: () => onOpenMessenger(
              MessengerKind.discord,
              discord?.hwnd,
            ),
          ),
        ),
      ],
    );
  }

  MessengerWindowState? _firstByKind(MessengerKind kind) {
    for (final item in windows) {
      if (item.kind == kind) return item;
    }
    return null;
  }
}

class _MessengerStatusPill extends StatelessWidget {
  const _MessengerStatusPill({
    required this.palette,
    required this.label,
    required this.color,
    required this.icon,
    required this.state,
    required this.unreadOverride,
    required this.onTap,
  });

  final IslandPalette palette;
  final String label;
  final Color color;
  final IconData icon;
  final MessengerWindowState? state;
  final int? unreadOverride;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final unread = unreadOverride ?? (state?.unreadCount ?? 0);
    final statusText = unread > 0
        ? 'Новых: $unread'
        : (state == null ? 'Открыть' : 'Нет новых');

    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: <Widget>[
              Icon(
                icon,
                size: 16,
                color: state != null ? color : palette.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: unread > 0 ? color : palette.textMuted,
                        fontSize: 10,
                        fontWeight:
                            unread > 0 ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
