import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/system_notification.dart';
import '../../domain/repositories/system_notification_repository.dart';

/// Контроллер перехвата системных уведомлений Windows и их отображения внутри острова.
final class NotificationsController extends ChangeNotifier {
  NotificationsController({
    required this._repository,
    required this._shouldRemoveFromActionCenter,
    required this._onlyMessengers,
    required this._isBannerAllowed,
    required this._onNewNotification,
  });

  static const int _maxHistory = 30;

  final SystemNotificationRepository _repository;
  final bool Function() _shouldRemoveFromActionCenter;
  final bool Function() _onlyMessengers;
  final bool Function() _isBannerAllowed;
  final void Function(SystemNotification notification) _onNewNotification;

  NotificationAccessStatus _accessStatus = const NotificationAccessUnknown();
  List<SystemNotification> _history = const <SystemNotification>[];
  final Set<int> _seenIds = <int>{};

  Timer? _pollTimer;
  bool _isPolling = false;
  bool _disposed = false;

  /// Текущий статус доступа к `UserNotificationListener`.
  NotificationAccessStatus get accessStatus => _accessStatus;

  /// Неизменяемый список перехваченных уведомлений (новые сверху).
  List<SystemNotification> get history => _history;

  /// Количество уведомлений в локальной ленте острова.
  int get count => _history.length;

  /// Проверяет права доступа и запускает периодический перехват уведомлений.
  Future<void> initialize() async {
    await refreshAccessStatus();
    if (_disposed) return;

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => unawaited(pollOnce()),
    );
  }

  /// Повторно запрашивает статус доступа у Windows.
  Future<void> refreshAccessStatus() async {
    final result = await _repository.checkAccessStatus();
    if (_disposed) return;
    _accessStatus =
        result.valueOrNull ?? const NotificationAccessUnknown();
    notifyListeners();
    if (_accessStatus is NotificationAccessAllowed) {
      await pollOnce();
    }
  }

  /// Выполняет один цикл перехвата уведомлений (и удаления их из бокового меню Windows).
  Future<void> pollOnce() async {
    if (_isPolling ||
        _disposed ||
        _accessStatus is! NotificationAccessAllowed) {
      return;
    }
    _isPolling = true;
    try {
      final result = await _repository.pollNotifications(
        removeFromActionCenter: _shouldRemoveFromActionCenter(),
        onlyMessengers: _onlyMessengers(),
      );
      final incoming = result.valueOrNull;
      if (incoming == null || incoming.isEmpty || _disposed) return;

      final newlyReceived = <SystemNotification>[];
      for (final item in incoming) {
        if (_seenIds.add(item.id)) {
          newlyReceived.add(item);
        }
      }

      if (newlyReceived.isEmpty) return;

      // Сортируем от новых к старым и ограничиваем историю.
      newlyReceived.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      final merged = <SystemNotification>[...newlyReceived, ..._history];
      _history = List<SystemNotification>.unmodifiable(
        merged.take(_maxHistory),
      );
      notifyListeners();

      if (_isBannerAllowed()) {
        _onNewNotification(newlyReceived.first);
      }
    } finally {
      _isPolling = false;
    }
  }

  /// Удаляет одно уведомление из локальной ленты острова.
  void dismissItem(int id) {
    _history = List<SystemNotification>.unmodifiable(
      _history.where((item) => item.id != id),
    );
    notifyListeners();
  }

  /// Очищает всю локальную ленту уведомлений.
  void clearAll() {
    if (_history.isEmpty) return;
    _history = const <SystemNotification>[];
    notifyListeners();
  }

  /// Открывает системные параметры уведомлений Windows.
  Future<void> openSystemSettings() =>
      _repository.openSystemPermissionSettings();

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }
}

