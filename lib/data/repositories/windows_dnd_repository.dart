import '../../core/result/result.dart';
import '../../domain/repositories/dnd_repository.dart';
import '../datasources/windows_native_datasource.dart';

/// Репозиторий переключения системного режима «Не беспокоить» Windows.
final class WindowsDndRepository implements DndRepository {
  const WindowsDndRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<bool>> setSystemDnd(bool enabled) async {
    final raw = await _nativeDataSource.invoke<bool>('setSystemDnd', enabled);
    return raw.map((value) => value ?? false);
  }
}

