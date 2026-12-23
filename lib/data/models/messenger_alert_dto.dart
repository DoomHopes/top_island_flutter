import '../../domain/entities/messenger_alert.dart';

/// DTO преобразования списка окон мессенджеров из нативного канала.
abstract final class MessengerWindowDto {
  /// Парсит список карт `pollMessengerWindows` в неизменяемый список сущностей.
  static List<MessengerWindowState> fromChannelList(List<Object?>? rawList) {
    if (rawList == null || rawList.isEmpty) {
      return const <MessengerWindowState>[];
    }

    final states = <MessengerWindowState>[];
    for (final item in rawList) {
      if (item is! Map<Object?, Object?>) continue;
      final kindRaw = item['kind'] as String?;
      final kind = switch (kindRaw) {
        'telegram' => MessengerKind.telegram,
        'discord' => MessengerKind.discord,
        _ => null,
      };
      if (kind == null) continue;

      final hwndRaw = item['hwnd'];
      final hwnd = hwndRaw is int ? hwndRaw : (hwndRaw is num ? hwndRaw.toInt() : 0);
      final title = (item['windowTitle'] as String?) ?? '';
      final unreadRaw = item['unreadCount'];
      final unread =
          unreadRaw is int ? unreadRaw : (unreadRaw is num ? unreadRaw.toInt() : 0);
      final directRaw = item['directMentionCount'];
      final direct =
          directRaw is int ? directRaw : (directRaw is num ? directRaw.toInt() : 0);
      final isCallWindow = item['isCallWindow'] is bool
          ? item['isCallWindow']! as bool
          : false;

      states.add(
        MessengerWindowState(
          kind: kind,
          hwnd: hwnd,
          windowTitle: title,
          unreadCount: unread < 0 ? 0 : unread,
          directMentionCount: direct < 0 ? 0 : direct,
          isCallWindow: isCallWindow,
        ),
      );
    }

    return List<MessengerWindowState>.unmodifiable(states);
  }
}

