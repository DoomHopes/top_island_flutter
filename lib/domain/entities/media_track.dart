import 'dart:typed_data';

import 'package:meta/meta.dart';

/// Состояние воспроизведения системного медиаплеера Windows.
enum MediaPlaybackStatus {
  stopped,
  playing,
  paused,
  unknown,
}

/// Информация о текущем медиатреке из Windows SMTC.
@immutable
final class MediaTrack {
  const MediaTrack({
    required this.title,
    required this.artist,
    required this.album,
    required this.status,
    required this.sourceAppId,
    required this.position,
    required this.duration,
    this.thumbnailBytes,
  });

  /// Пустое состояние, когда медиа не воспроизводится.
  static const MediaTrack empty = MediaTrack(
    title: '',
    artist: '',
    album: '',
    status: MediaPlaybackStatus.stopped,
    sourceAppId: '',
    position: Duration.zero,
    duration: Duration.zero,
  );

  /// Название трека.
  final String title;

  /// Исполнитель.
  final String artist;

  /// Альбом.
  final String album;

  /// Статус воспроизведения.
  final MediaPlaybackStatus status;

  /// Идентификатор приложения-источника (Spotify, Яндекс Музыка и др.).
  final String sourceAppId;

  /// Текущая позиция воспроизведения.
  final Duration position;

  /// Общая длительность трека.
  final Duration duration;

  /// Сырые байты обложки трека (PNG/JPEG), если доступны.
  final Uint8List? thumbnailBytes;

  /// Признак наличия активной медиасессии с названием трека.
  bool get hasTrack => title.trim().isNotEmpty;

  /// Признак активного воспроизведения.
  bool get isPlaying => status == MediaPlaybackStatus.playing;

  /// Доля прогресса воспроизведения в диапазоне `0.0..1.0`.
  double get progress {
    if (duration.inMilliseconds <= 0) {
      return 0;
    }
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  MediaTrack copyWith({
    String? title,
    String? artist,
    String? album,
    MediaPlaybackStatus? status,
    String? sourceAppId,
    Duration? position,
    Duration? duration,
    Uint8List? thumbnailBytes,
    bool clearThumbnail = false,
  }) {
    return MediaTrack(
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      status: status ?? this.status,
      sourceAppId: sourceAppId ?? this.sourceAppId,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      thumbnailBytes:
          clearThumbnail ? null : (thumbnailBytes ?? this.thumbnailBytes),
    );
  }
}

/// Команда управления системным медиаплеером.
enum MediaCommand {
  playPause,
  next,
  previous,
}

