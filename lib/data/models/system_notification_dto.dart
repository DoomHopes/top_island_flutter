import 'dart:typed_data';

import '../../domain/entities/messenger_alert.dart';
import '../../domain/entities/system_notification.dart';

/// DTO преобразования ответов нативного `UserNotificationListener` в доменные сущности.
abstract final class SystemNotificationDto {
  /// Парсит строковый статус доступа в `sealed class` [NotificationAccessStatus].
  static NotificationAccessStatus statusFromRaw(String? raw) {
    return switch (raw) {
      'allowed' => const NotificationAccessAllowed(),
      'denied' => const NotificationAccessDenied(),
      'noPackageIdentity' => const NotificationAccessNeedsMsix(),
      _ => const NotificationAccessUnknown(),
    };
  }

  /// Парсит список системных уведомлений из нативного канала.
  static List<SystemNotification> listFromChannel(List<Object?>? rawList) {
    if (rawList == null || rawList.isEmpty) {
      return const <SystemNotification>[];
    }

    final result = <SystemNotification>[];
    for (final item in rawList) {
      if (item is! Map<Object?, Object?>) continue;

      final idRaw = item['id'];
      final id = idRaw is int ? idRaw : (idRaw is num ? idRaw.toInt() : 0);
      final appName = (item['appName'] as String?)?.trim() ?? 'Windows';
      final appId = (item['appId'] as String?) ?? '';
      final title = (item['title'] as String?)?.trim() ?? '';
      final body = (item['body'] as String?)?.trim() ?? '';

      final msRaw = item['receivedAtMs'];
      final receivedAtMs =
          msRaw is int ? msRaw : (msRaw is num ? msRaw.toInt() : 0);
      final receivedAt = receivedAtMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(receivedAtMs)
          : DateTime.now();

      final kindRaw = (item['messengerKind'] as String?) ?? '';
      final messengerKind = switch (kindRaw) {
        'telegram' => MessengerKind.telegram,
        'discord' => MessengerKind.discord,
        _ => null,
      };
      final isIncomingCall = item['isIncomingCall'] is bool
          ? item['isIncomingCall']! as bool
          : false;
      final rawIcon = item['iconBytes'];
      final Uint8List? iconBytes = switch (rawIcon) {
        final Uint8List bytes when bytes.isNotEmpty =>
          Uint8List.fromList(bytes),
        final List<int> list when list.isNotEmpty => Uint8List.fromList(list),
        _ => null,
      };

      result.add(
        SystemNotification(
          id: id,
          appName: appName.isEmpty ? 'Windows' : appName,
          appId: appId,
          title: title.isEmpty ? appName : title,
          body: body,
          receivedAt: receivedAt,
          messengerKind: messengerKind,
          isIncomingCall: isIncomingCall,
          iconBytes: iconBytes,
        ),
      );
    }

    return List<SystemNotification>.unmodifiable(result);
  }
}

