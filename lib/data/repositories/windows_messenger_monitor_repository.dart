import '../../core/result/result.dart';
import '../../domain/entities/messenger_alert.dart';
import '../../domain/repositories/messenger_monitor_repository.dart';
import '../datasources/windows_native_datasource.dart';
import '../models/messenger_alert_dto.dart';

/// Репозиторий опроса окон Telegram и Discord через Win32.
final class WindowsMessengerMonitorRepository
    implements MessengerMonitorRepository {
  const WindowsMessengerMonitorRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<List<MessengerWindowState>>> pollMessengerWindows() async {
    final raw =
        await _nativeDataSource.invoke<List<Object?>>('pollMessengerWindows');
    return raw.map(MessengerWindowDto.fromChannelList);
  }
}

