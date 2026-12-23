import '../../core/result/result.dart';
import '../../domain/entities/sound_effect_kind.dart';
import '../../domain/repositories/sound_repository.dart';
import '../datasources/windows_native_datasource.dart';

/// Репозиторий воспроизведения звуков уведомлений и звонков через Win32 `PlaySoundW`.
final class WindowsSoundRepository implements SoundRepository {
  const WindowsSoundRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<bool>> play(
    SoundEffectKind kind, {
    String? customPath,
    bool loop = false,
  }) async {
    final result = await _nativeDataSource.invoke<bool>(
      'playSoundEffect',
      <String, Object>{
        'kind': kind.name,
        'customPath': customPath ?? '',
        'loop': loop,
      },
    );
    return result.map((value) => value ?? false);
  }

  @override
  Future<Result<void>> stop() async {
    final result = await _nativeDataSource.invoke<void>('stopSound');
    return result.map((_) {});
  }

  @override
  Future<Result<String?>> pickCustomWavFile() {
    return _nativeDataSource.invoke<String>('pickWavFile');
  }
}

