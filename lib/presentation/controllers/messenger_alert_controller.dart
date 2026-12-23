import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/messenger_alert.dart';
import '../../domain/repositories/messenger_monitor_repository.dart';

/// Контроллер мониторинга новых сообщений в Telegram и Discord.
final class MessengerAlertController extends ChangeNotifier {
  MessengerAlertController({
    required this._repository,
    required this._isAlertsAllowed,
    required this._onNewAlert,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MessengerMonitorRepository _repository;
  final bool Function() _isAlertsAllowed;
  final void Function(MessengerAlert alert) _onNewAlert;
  final DateTime Function() _clock;

  final Map<int, int> _lastUnreadByHwnd = <int, int>{};
  List<MessengerWindowState> _windows = const <MessengerWindowState>[];
  Timer? _pollTimer;
  bool _initialized = false;
  bool _isPolling = false;
  bool _disposed = false;

  /// Актуальный список отслеживаемых окон мессенджеров.
  List<MessengerWindowState> get windows => _windows;

  /// Суммарное количество непрочитанных сообщений во всех открытых мессенджерах.
  int get totalUnreadCount =>
      _windows.fold<int>(0, (sum, item) => sum + item.unreadCount);

  /// Запускает периодический опрос окон Telegram и Discord.
  void startPolling() {
    if (_pollTimer != null) return;
    unawaited(pollOnce());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(pollOnce()),
    );
  }

  /// Выполняет один цикл опроса и генерирует оповещения при росте непрочитанных.
  Future<void> pollOnce() async {
    if (_isPolling || _disposed) return;
    _isPolling = true;
    try {
      final result = await _repository.pollMessengerWindows();
      final polled = result.valueOrNull;
      if (polled == null || _disposed) return;

      final activeHwnds = <int>{};
      for (final win in polled) {
        activeHwnds.add(win.hwnd);
        final previous = _lastUnreadByHwnd[win.hwnd] ?? 0;
        _lastUnreadByHwnd[win.hwnd] = win.unreadCount;

        if (_initialized &&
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

      _lastUnreadByHwnd.removeWhere((hwnd, _) => !activeHwnds.contains(hwnd));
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
