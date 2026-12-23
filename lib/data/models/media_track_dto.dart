import 'dart:typed_data';

import '../../domain/entities/media_track.dart';

/// DTO преобразования ответа нативного SMTC-моста в сущность [MediaTrack].
abstract final class MediaTrackDto {
  /// Безопасно парсит карту, полученную из `MethodChannel`.
  static MediaTrack fromChannelMap(Map<Object?, Object?>? map) {
    if (map == null) {
      return MediaTrack.empty;
    }

    final title = (map['title'] as String?) ?? '';
    final artist = (map['artist'] as String?) ?? '';
    final album = (map['album'] as String?) ?? '';
    final sourceAppId = (map['sourceAppId'] as String?) ?? '';
    final statusRaw = (map['status'] as String?) ?? 'stopped';
    final positionMs = _parseInt(map['positionMs']);
    final durationMs = _parseInt(map['durationMs']);

    Uint8List? thumbnailBytes;
    final rawThumb = map['thumbnailBytes'];
    if (rawThumb is Uint8List && rawThumb.isNotEmpty) {
      thumbnailBytes = rawThumb;
    }

    return MediaTrack(
      title: title,
      artist: artist,
      album: album,
      status: _parseStatus(statusRaw),
      sourceAppId: sourceAppId,
      position: Duration(milliseconds: positionMs < 0 ? 0 : positionMs),
      duration: Duration(milliseconds: durationMs < 0 ? 0 : durationMs),
      thumbnailBytes: thumbnailBytes,
    );
  }

  static MediaPlaybackStatus _parseStatus(String raw) {
    return switch (raw) {
      'playing' => MediaPlaybackStatus.playing,
      'paused' => MediaPlaybackStatus.paused,
      'stopped' => MediaPlaybackStatus.stopped,
      _ => MediaPlaybackStatus.unknown,
    };
  }

  static int _parseInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}

