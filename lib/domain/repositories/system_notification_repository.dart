import '../../core/result/result.dart';
import '../entities/system_notification.dart';

/// Контракт перехвата системных уведомлений Windows и управления боковым меню ОС.
abstract interface class SystemNotificationRepository {
  /// Проверяет наличие Package Identity и разрешение пользователя на чтение уведомлений.
  Future<Result<NotificationAccessStatus>> checkAccessStatus();

  /// Опрашивает системные уведомления и при необходимости удаляет их из бокового меню Windows.
  Future<Result<List<SystemNotification>>> pollNotifications({
    required bool removeFromActionCenter,
    required bool onlyMessengers,
  });

  /// Открывает системный раздел «Параметры → Конфиденциальность → Уведомления».
  Future<Result<void>> openSystemPermissionSettings();

  /// Восстанавливает системные баннеры Windows (`ShowBanner = 1`) для подавленных приложений.
  Future<Result<void>> restoreWindowsBanners();
}

