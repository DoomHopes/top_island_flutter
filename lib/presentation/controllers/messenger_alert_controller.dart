import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/messenger_alert.dart';
import '../../domain/repositories/messenger_monitor_repository.dart';

/// Контроллер мониторинга окон Telegram и Discord (fallback + детектор окон звонков).
final class MessengerAlertController extends ChangeNotifier {
  MessengerAlertController({
    required this._repository,
    required this._isAlertsAllowed,
    required this._isSystemListenerActive,
    required this._onNewAlert,
    required this._onCallWindowDetected,
    this._onDiscordDirectMention,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MessengerMonitorRepository _repository;
  final bool Function() _isAlertsAllowed;
  final bool Function() _isSystemListenerActive;
  final void Function(MessengerAlert alert) _onNewAlert;
  final void Function(MessengerKind kind, String windowTitle)
      _onCallWindowDetected;
  final void Function(int directCount, String windowTitle)?
      _onDiscordDirectMention;
  final DateTime Function() _clock;

  final Map<int, int> _lastUnreadByHwnd = <int, int>{};
  final Map<int, int> _lastDirectByHwnd = <int, int>{};
  final Set<int> _activeCallHwnds = <int>{};
  List<MessengerWindowState> _windows = const <MessengerWindowState>[];
  Timer? _pollTimer;
  bool _initialized = false;
  bool _isPolling = false;
  bool _disposed = false;

  /// Актуальный список отслеживаемых окон мессенджеров.
  List<MessengerWindowState> get windows => _windows;

  /// Суммарное количество непрочитанных из заголовков окон (используется только без MSIX).
  int get totalUnreadCount =>
      _windows.fold<int>(0, (sum, item) => sum + item.unreadCount);

  /// Запускает периодический опрос окон Telegram и Discord (1 сек для быстрой реакции на звонки).
  void startPolling() {
    if (_pollTimer != null) return;
    unawaited(pollOnce());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(pollOnce()),
    );
  }

  /// Выполняет один цикл опроса: детектирует окна звонков и (если нет MSIX) рост заголовка.
  Future<void> pollOnce() async {
    if (_isPolling || _disposed) return;
    _isPolling = true;
    try {
      final result = await _repository.pollMessengerWindows();
      final polled = result.valueOrNull;
      if (polled == null || _disposed) return;

      final currentHwnds = <int>{};
      final currentCallHwnds = <int>{};

      for (final win in polled) {
        currentHwnds.add(win.hwnd);

        // Детектор отдельного окна звонка работает всегда (и в MSIX, и без него).
        if (win.isCallWindow) {
          currentCallHwnds.add(win.hwnd);
          if (!_activeCallHwnds.contains(win.hwnd) && _isAlertsAllowed()) {
            _onCallWindowDetected(win.kind, win.windowTitle);
          }
          continue;
        }

        final previous = _lastUnreadByHwnd[win.hwnd] ?? 0;
        _lastUnreadByHwnd[win.hwnd] = win.unreadCount;

        final previousDirect = _lastDirectByHwnd[win.hwnd] ?? 0;
        _lastDirectByHwnd[win.hwnd] = win.directMentionCount;

        // Для Discord число "(N)" в заголовке появляется только на ЛС и @упоминания
        // (замьюченные каналы его не меняют) — используем как умный fallback даже при MSIX.
        if (_initialized &&
            win.kind == MessengerKind.discord &&
            win.directMentionCount > previousDirect &&
            _isSystemListenerActive() &&
            _onDiscordDirectMention != null) {
          _onDiscordDirectMention(win.directMentionCount, win.windowTitle);
          continue;
        }

        // Если активен MSIX UserNotificationListener, НЕ показываем баннеры по заголовку окна,
        // чтобы сообщения из замьюченных (mute) каналов никогда не тревожили пользователя.
        if (_initialized &&
            !_isSystemListenerActive() &&
            win.unreadCount > previous &&
            _isAlertsAllowed()) {
          final label = switch (win.kind) {
            MessengerKind.telegram => 'Telegram',
            MessengerKind.discord => 'Discord',
          };
          _onNewAlert(
            MessengerAlert(
              kind: win.kind,
              hwnd: win.hwnd,
              title: label,
              subtitle: win.unreadCount == 1
                  ? 'Новое сообщение'
                  : 'Новые сообщения: ${win.unreadCount}',
              unreadCount: win.unreadCount,
              timestamp: _clock(),
            ),
          );
        }
      }

      _activeCallHwnds
        ..clear()
        ..addAll(currentCallHwnds);
      _lastUnreadByHwnd.removeWhere((hwnd, _) => !currentHwnds.contains(hwnd));
      _lastDirectByHwnd.removeWhere((hwnd, _) => !currentHwnds.contains(hwnd));
      _initialized = true;
      _windows = List<MessengerWindowState>.unmodifiable(polled);
      notifyListeners();
    } finally {
      _isPolling = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }
}
