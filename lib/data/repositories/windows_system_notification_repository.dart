import '../../core/result/result.dart';
import '../../domain/entities/system_notification.dart';
import '../../domain/repositories/system_notification_repository.dart';
import '../datasources/windows_native_datasource.dart';
import '../models/system_notification_dto.dart';

/// Репозиторий перехвата системных уведомлений Windows и очистки бокового меню ОС.
final class WindowsSystemNotificationRepository
    implements SystemNotificationRepository {
  const WindowsSystemNotificationRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<NotificationAccessStatus>> checkAccessStatus() async {
    final raw =
        await _nativeDataSource.invoke<String>('getNotificationAccessStatus');
    return raw.map(SystemNotificationDto.statusFromRaw);
  }

  @override
  Future<Result<List<SystemNotification>>> pollNotifications({
    required bool removeFromActionCenter,
    required bool onlyMessengers,
  }) async {
    final raw = await _nativeDataSource.invoke<List<Object?>>(
      'pollSystemNotifications',
      <String, Object>{
        'removeFromActionCenter': removeFromActionCenter,
        'onlyMessengers': onlyMessengers,
      },
    );
    return raw.map(SystemNotificationDto.listFromChannel);
  }

  @override
  Future<Result<void>> openSystemPermissionSettings() async {
    final raw =
        await _nativeDataSource.invoke<void>('openNotificationSettings');
    return raw.map((_) {});
  }

  @override
  Future<Result<void>> restoreWindowsBanners() async {
    final raw = await _nativeDataSource.invoke<void>('restoreWindowsBanners');
    return raw.map((_) {});
  }
}

