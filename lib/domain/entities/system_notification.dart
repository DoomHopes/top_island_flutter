import 'dart:typed_data';

import 'package:meta/meta.dart';

import 'messenger_alert.dart';

/// Тип тестового уведомления для ручной проверки анимации, баннера и звука.
enum TestNotificationPreset {
  telegram,
  discord,
  system,
  incomingCall,
}

/// Статус доступа приложения к системным уведомлениям Windows (`UserNotificationListener`).
@immutable
sealed class NotificationAccessStatus {
  const NotificationAccessStatus();
}

/// Доступ к системным уведомлениям разрешён.
@immutable
final class NotificationAccessAllowed extends NotificationAccessStatus {
  const NotificationAccessAllowed();
}

/// Пользователь запретил доступ к системным уведомлениям в параметрах Windows.
@immutable
final class NotificationAccessDenied extends NotificationAccessStatus {
  const NotificationAccessDenied();
}

/// Приложение запущено без Package Identity (MSIX), нужен запуск из MSIX-пакета.
@immutable
final class NotificationAccessNeedsMsix extends NotificationAccessStatus {
  const NotificationAccessNeedsMsix();
}

/// Статус доступа ещё не определён или не поддерживается.
@immutable
final class NotificationAccessUnknown extends NotificationAccessStatus {
  const NotificationAccessUnknown();
}

/// Перехваченное системное уведомление Windows для показа в Top Island.
@immutable
final class SystemNotification {
  const SystemNotification({
    required this.id,
    required this.appName,
    required this.appId,
    required this.title,
    required this.body,
    required this.receivedAt,
    this.messengerKind,
    this.isIncomingCall = false,
    this.iconBytes,
  });

  /// Системный идентификатор уведомления Windows.
  final int id;

  /// Отображаемое название приложения-источника.
  final String appName;

  /// Идентификатор приложения (`AppUserModelId`).
  final String appId;

  /// Заголовок уведомления (обычно имя отправителя или чата).
  final String title;

  /// Текст сообщения / уведомления.
  final String body;

  /// Время получения уведомления.
  final DateTime receivedAt;

  /// Распознанный мессенджер (Telegram / Discord), если применимо.
  final MessengerKind? messengerKind;

  /// Признак входящего голосового/видеозвонка.
  final bool isIncomingCall;

  /// Байты иконки/логотипа приложения-отправителя из Windows (PNG/JPEG), если доступны.
  final Uint8List? iconBytes;

  /// Признак того, что уведомление пришло из Telegram или Discord.
  bool get isFromMessenger => messengerKind != null;
}

