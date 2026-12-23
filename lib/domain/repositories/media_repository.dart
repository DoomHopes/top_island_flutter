import '../../core/result/result.dart';
import '../entities/media_track.dart';

/// Контракт работы с системным медиаплеером Windows (SMTC).
abstract interface class MediaRepository {
  /// Запрашивает актуальное состояние текущего медиатрека.
  Future<Result<MediaTrack>> getCurrentTrack();

  /// Отправляет команду управления воспроизведением.
  Future<Result<void>> sendCommand(MediaCommand command);
}

