import '../../core/result/result.dart';
import '../../domain/repositories/fullscreen_detector_repository.dart';
import '../datasources/windows_native_datasource.dart';

/// Репозиторий обнаружения полноэкранных игр и видео в Windows.
final class WindowsFullscreenDetectorRepository
    implements FullscreenDetectorRepository {
  const WindowsFullscreenDetectorRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<bool>> isFullscreenActive() async {
    final raw = await _nativeDataSource.invoke<bool>('isFullscreenActive');
    return raw.map((value) => value ?? false);
  }
}

