import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/media_track.dart';
import '../../domain/repositories/media_repository.dart';

/// Контроллер системного медиаплеера Windows (SMTC).
final class MediaController extends ChangeNotifier {
  MediaController(this._mediaRepository);

  final MediaRepository _mediaRepository;
  Timer? _pollTimer;
  bool _isPolling = false;
  bool _disposed = false;

  MediaTrack _track = MediaTrack.empty;

  /// Актуальная информация о текущем треке.
  MediaTrack get track => _track;

  /// Запускает периодический опрос системной медиасессии.
  void startPolling() {
    if (_pollTimer != null) return;
    unawaited(refresh());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(refresh()),
    );
  }

  /// Принудительно обновляет состояние трека.
  Future<void> refresh() async {
    if (_isPolling || _disposed) return;
    _isPolling = true;
    try {
      final result = await _mediaRepository.getCurrentTrack();
      final next = result.valueOrNull;
      if (!_disposed && next != null && _hasMeaningfulChange(_track, next)) {
        _track = next;
        notifyListeners();
      }
    } finally {
      _isPolling = false;
    }
  }

  /// Отправляет команду управления плеером и сразу запрашивает обновление.
  Future<void> sendCommand(MediaCommand command) async {
    await _mediaRepository.sendCommand(command);
    await Future<void>.delayed(const Duration(milliseconds: 180));
    await refresh();
  }

  bool _hasMeaningfulChange(MediaTrack oldTrack, MediaTrack newTrack) {
    return oldTrack.title != newTrack.title ||
        oldTrack.artist != newTrack.artist ||
        oldTrack.status != newTrack.status ||
        oldTrack.position.inSeconds != newTrack.position.inSeconds ||
        oldTrack.duration.inSeconds != newTrack.duration.inSeconds ||
        (oldTrack.thumbnailBytes?.length ?? 0) !=
            (newTrack.thumbnailBytes?.length ?? 0);
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }
}

