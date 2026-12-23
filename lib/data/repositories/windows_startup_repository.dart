import '../../core/result/result.dart';
import '../../domain/repositories/startup_repository.dart';
import '../datasources/windows_native_datasource.dart';

/// Репозиторий автозапуска приложения через реестр Windows (`HKCU\...\Run`).
final class WindowsStartupRepository implements StartupRepository {
  const WindowsStartupRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<bool>> isRunOnStartupEnabled() async {
    final raw = await _nativeDataSource.invoke<bool>('isRunOnStartupEnabled');
    return raw.map((value) => value ?? false);
  }

  @override
  Future<Result<bool>> setRunOnStartup(bool enabled) async {
    final raw =
        await _nativeDataSource.invoke<bool>('setRunOnStartup', enabled);
    return raw.map((value) => value ?? false);
  }
}

