import '../../core/result/result.dart';
import '../../domain/entities/media_track.dart';
import '../../domain/repositories/media_repository.dart';
import '../datasources/windows_native_datasource.dart';
import '../models/media_track_dto.dart';

/// Репозиторий системного медиаплеера Windows (SMTC).
final class WindowsMediaRepository implements MediaRepository {
  const WindowsMediaRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<MediaTrack>> getCurrentTrack() async {
    final raw =
        await _nativeDataSource.invoke<Map<Object?, Object?>>('getMediaTrack');
    return raw.map(MediaTrackDto.fromChannelMap);
  }

  @override
  Future<Result<void>> sendCommand(MediaCommand command) async {
    final commandName = switch (command) {
      MediaCommand.playPause => 'playPause',
      MediaCommand.next => 'next',
      MediaCommand.previous => 'previous',
    };
    final result =
        await _nativeDataSource.invoke<bool>('sendMediaCommand', commandName);
    return result.map((_) {});
  }
}

