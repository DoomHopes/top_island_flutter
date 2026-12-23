import 'package:meta/meta.dart';

/// Поддерживаемый мессенджер для оповещений в острове.
enum MessengerKind {
  telegram,
  discord,
}

/// Снимок состояния окна мессенджера с количеством непрочитанных сообщений.
@immutable
final class MessengerWindowState {
  const MessengerWindowState({
    required this.kind,
    required this.hwnd,
    required this.windowTitle,
    required this.unreadCount,
    this.directMentionCount = 0,
    this.isCallWindow = false,
  });

  /// Тип мессенджера.
  final MessengerKind kind;

  /// Дескриптор окна Windows (`HWND`) для быстрого перехода.
  final int hwnd;

  /// Заголовок окна мессенджера.
  final String windowTitle;

  /// Количество непрочитанных сообщений (0, если нет).
  final int unreadCount;

  /// Количество прямых ЛС / `@упоминаний` из счётчика `(N)` в заголовке окна.
  final int directMentionCount;

  /// Признак отдельного всплывающего окна звонка (например, Telegram Call).
  final bool isCallWindow;
}

/// Событие оповещения о новых сообщениях в мессенджере.
@immutable
final class MessengerAlert {
  const MessengerAlert({
    required this.kind,
    required this.hwnd,
    required this.title,
    required this.subtitle,
    required this.unreadCount,
    required this.timestamp,
  });

  /// Мессенджер-источник.
  final MessengerKind kind;

  /// Дескриптор окна для активации по клику.
  final int hwnd;

  /// Заголовок баннера (например, `Telegram`).
  final String title;

  /// Подзаголовок баннера (например, `Новые сообщения: 3`).
  final String subtitle;

  /// Текущее число непрочитанных сообщений.
  final int unreadCount;

  /// Время получения оповещения.
  final DateTime timestamp;
}

