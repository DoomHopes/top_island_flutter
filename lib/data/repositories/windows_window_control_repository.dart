import '../../core/result/result.dart';
import '../../domain/entities/messenger_alert.dart';
import '../../domain/repositories/window_control_repository.dart';
import '../datasources/windows_native_datasource.dart';

/// Репозиторий управления окном острова, click-through регионом и звуком уведомлений.
final class WindowsWindowControlRepository implements WindowControlRepository {
  const WindowsWindowControlRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<void>> setInteractiveRect({
    required double left,
    required double top,
    required double width,
    required double height,
    required double cornerRadius,
  }) async {
    final result = await _nativeDataSource.invoke<void>(
      'setInteractiveRect',
      <String, Object>{
        'left': left,
        'top': top,
        'width': width,
        'height': height,
        'cornerRadius': cornerRadius,
      },
    );
    return result.map((_) {});
  }

  @override
  Future<Result<void>> setWindowVisible(bool visible) async {
    final result =
        await _nativeDataSource.invoke<void>('setWindowVisible', visible);
    return result.map((_) {});
  }

  @override
  Future<Result<void>> focusWindow(int hwnd) async {
    final result = await _nativeDataSource.invoke<bool>('focusWindow', hwnd);
    return result.map((_) {});
  }

  @override
  Future<Result<bool>> openOrFocusMessenger(
    MessengerKind kind, {
    int? hwnd,
  }) async {
    final kindName = switch (kind) {
      MessengerKind.telegram => 'telegram',
      MessengerKind.discord => 'discord',
    };
    final result = await _nativeDataSource.invoke<bool>(
      'openOrFocusApp',
      <String, Object>{
        'kind': kindName,
        'hwnd': hwnd ?? 0,
      },
    );
    return result.map((value) => value ?? false);
  }

  @override
  Future<Result<void>> playAlertSound() async {
    final result = await _nativeDataSource.invoke<void>('playAlertSound');
    return result.map((_) {});
  }

  @override
  Future<Result<void>> quitApplication() async {
    final result = await _nativeDataSource.invoke<void>('quitApplication');
    return result.map((_) {});
  }
}

