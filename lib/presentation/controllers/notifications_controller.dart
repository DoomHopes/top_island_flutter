import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/logging/app_logger.dart';
import '../../domain/entities/messenger_alert.dart';
import '../../domain/entities/sound_effect_kind.dart';
import '../../domain/entities/system_notification.dart';
import '../../domain/repositories/sound_repository.dart';
import '../../domain/repositories/system_notification_repository.dart';

/// Контроллер перехвата незамьюченных уведомлений и звонков Windows с раздельными звуками.
final class NotificationsController extends ChangeNotifier {
  NotificationsController({
    required this._repository,
    required this._soundRepository,
    required this._shouldRemoveFromActionCenter,
    required this._onlyMessengers,
    required this._isBannerAllowed,
    required this._isSoundAllowed,
    required this._getMutedSenders,
    required this._getCustomSoundPath,
    required this._onNewNotification,
    required this._onIncomingCall,
    this._onTestNotification,
    this._logger,
  });

  static const int _maxHistory = 30;

  final SystemNotificationRepository _repository;
  final SoundRepository _soundRepository;
  final bool Function() _shouldRemoveFromActionCenter;
  final bool Function() _onlyMessengers;
  final bool Function() _isBannerAllowed;
  final bool Function() _isSoundAllowed;
  final List<String> Function() _getMutedSenders;
  final String? Function(SoundEffectKind kind) _getCustomSoundPath;
  final void Function(SystemNotification notification) _onNewNotification;
  final void Function(SystemNotification call) _onIncomingCall;
  final void Function(SystemNotification notification)? _onTestNotification;
  final AppLogger? _logger;

  NotificationAccessStatus _accessStatus = const NotificationAccessUnknown();
  List<SystemNotification> _history = const <SystemNotification>[];
  final Set<int> _seenIds = <int>{};
  final Map<MessengerKind, int> _unreadByMessenger = <MessengerKind, int>{};
  final Map<MessengerKind, DateTime> _lastSystemNotificationAt =
      <MessengerKind, DateTime>{};

  Timer? _pollTimer;
  bool _isPolling = false;
  bool _disposed = false;
  int _syntheticId = -1;

  /// Текущий статус доступа к `UserNotificationListener`.
  NotificationAccessStatus get accessStatus => _accessStatus;

  /// Активен ли полноценный перехват системных уведомлений Windows (без mute-каналов).
  bool get isSystemListenerActive =>
      _accessStatus is NotificationAccessAllowed;

  /// Неизменяемый список перехваченных уведомлений (новые сверху).
  List<SystemNotification> get history => _history;

  /// Количество уведомлений в локальной ленте острова.
  int get count => _history.length;

  /// Количество непрочитанных незамьюченных уведомлений для конкретного мессенджера.
  int unreadCountFor(MessengerKind kind) => _unreadByMessenger[kind] ?? 0;

  /// Суммарное количество непрочитанных незамьюченных уведомлений.
  int get totalUnreadCount =>
      _unreadByMessenger.values.fold<int>(0, (sum, v) => sum + v);

  /// Проверяет права доступа и запускает быстрый опрос системных уведомлений (500 мс).
  Future<void> initialize() async {
    await refreshAccessStatus();
    if (_disposed) return;

    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => unawaited(pollOnce()),
    );
  }

  /// Повторно запрашивает статус доступа у Windows.
  Future<void> refreshAccessStatus() async {
    final result = await _repository.checkAccessStatus();
    if (_disposed) return;
    _accessStatus = result.valueOrNull ?? const NotificationAccessUnknown();
    _logger?.info('Статус UserNotificationListener: $_accessStatus');
    notifyListeners();
    if (_accessStatus is NotificationAccessAllowed) {
      await pollOnce();
    }
  }

  /// Выполняет один цикл перехвата уведомлений (с фильтрацией mute-чатов и звонков).
  Future<void> pollOnce({bool fromSignal = false}) async {
    if (_isPolling ||
        _disposed ||
        _accessStatus is! NotificationAccessAllowed) {
      return;
    }
    _isPolling = true;
    try {
      final onlyMessengersFlag = _onlyMessengers();
      final result = await _repository.pollNotifications(
        removeFromActionCenter: _shouldRemoveFromActionCenter(),
        onlyMessengers: onlyMessengersFlag,
      );
      if (result.failureOrNull case final failure?) {
        _logger?.warning('Ошибка опроса уведомлений Windows: ${failure.message}');
        return;
      }
      final incoming = result.valueOrNull;
      if (incoming == null || incoming.isEmpty || _disposed) {
        if (fromSignal && !_disposed) {
          _logger?.debug(
            'Push-сигнал обработан, новых уведомлений нет '
            '(onlyMessengers=$onlyMessengersFlag)',
          );
        }
        return;
      }

      final mutedLower = _getMutedSenders()
          .map((s) => s.trim().toLowerCase())
          .where((s) => s.isNotEmpty)
          .toSet();

      final newlyReceived = <SystemNotification>[];
      for (final item in incoming) {
        if (!_seenIds.add(item.id)) continue;
        // Фильтруем локально замьюченные чаты/каналы.
        if (!item.isIncomingCall && _isMuted(item, mutedLower)) {
          _logger?.debug(
            'Уведомление отфильтровано (mute): [${item.appName}] ${item.title}',
          );
          continue;
        }
        _logger?.info(
          'Уведомление #${item.id} [${item.appName} | ${item.appId}] '
          'call=${item.isIncomingCall}: ${item.title} — ${item.body}',
        );
        newlyReceived.add(item);
      }

      if (newlyReceived.isEmpty) return;

      newlyReceived.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      final now = DateTime.now();
      for (final item in newlyReceived) {
        final kind = item.messengerKind;
        if (kind != null) {
          _lastSystemNotificationAt[kind] = now;
          if (!item.isIncomingCall) {
            _unreadByMessenger[kind] = (_unreadByMessenger[kind] ?? 0) + 1;
          }
        }
      }

      final merged = <SystemNotification>[...newlyReceived, ..._history];
      _history = List<SystemNotification>.unmodifiable(
        merged.take(_maxHistory),
      );
      notifyListeners();

      // Приоритет — входящий звонок, иначе показываем последнее сообщение.
      final incomingCall = _firstIncomingCall(newlyReceived);
      if (incomingCall != null) {
        _dispatchIncomingCall(incomingCall);
        return;
      }

      final latest = newlyReceived.first;
      if (_isBannerAllowed()) {
        _onNewNotification(latest);
        _playNotificationSound(latest);
      } else {
        _logger?.debug(
          'Баннер уведомления #${latest.id} пропущен (активен DND или уведомления отключены)',
        );
      }
    } finally {
      _isPolling = false;
    }
  }

  /// Регистрирует входящий звонок, обнаруженный через Win32-окно звонка мессенджера.
  void reportWindowIncomingCall({
    required MessengerKind kind,
    required String windowTitle,
  }) {
    if (_disposed) return;
    final label = switch (kind) {
      MessengerKind.telegram => 'Telegram',
      MessengerKind.discord => 'Discord',
    };
    final synthetic = SystemNotification(
      id: _syntheticId--,
      appName: label,
      appId: kind.name,
      title: label,
      body: windowTitle.isNotEmpty ? windowTitle : 'Входящий звонок',
      receivedAt: DateTime.now(),
      messengerKind: kind,
      isIncomingCall: true,
    );
    _dispatchIncomingCall(synthetic);
  }

  /// Fallback-уведомление для ЛС и `@упоминаний` Discord по счётчику `(N)` в заголовке окна.
  /// Не дублирует событие, если за последние 3 секунды уже приходил Windows Toast от Discord.
  void reportDiscordDirectFallback({
    required int directCount,
    required String windowTitle,
  }) {
    if (_disposed || directCount <= 0) return;

    final now = DateTime.now();
    final lastSystem = _lastSystemNotificationAt[MessengerKind.discord];
    if (lastSystem != null &&
        now.difference(lastSystem) < const Duration(seconds: 3)) {
      _logger?.debug(
        'Discord fallback пропущен: системный Toast уже получен ранее',
      );
      return;
    }

    final synthetic = SystemNotification(
      id: _syntheticId--,
      appName: 'Discord',
      appId: 'com.squirrel.Discord.Discord',
      title: 'Discord',
      body: directCount == 1
          ? 'Новое личное сообщение или упоминание'
          : 'Новых ЛС / упоминаний: $directCount',
      receivedAt: now,
      messengerKind: MessengerKind.discord,
    );

    _unreadByMessenger[MessengerKind.discord] =
        (_unreadByMessenger[MessengerKind.discord] ?? 0) + 1;
    _history = List<SystemNotification>.unmodifiable(
      <SystemNotification>[synthetic, ..._history].take(_maxHistory),
    );
    _logger?.info(
      'Discord fallback по заголовку окна "$windowTitle" (direct=$directCount)',
    );
    notifyListeners();

    if (_isBannerAllowed()) {
      _onNewNotification(synthetic);
      _playNotificationSound(synthetic);
    } else {
      _logger?.debug(
        'Баннер Discord fallback пропущен (активен DND или уведомления отключены)',
      );
    }
  }

  /// Отправляет тестовое уведомление выбранного типа для проверки баннера, анимации и звука.
  void triggerTestNotification(TestNotificationPreset preset) {
    if (_disposed) return;

    final now = DateTime.now();
    final SystemNotification synthetic = switch (preset) {
      TestNotificationPreset.telegram => SystemNotification(
          id: _syntheticId--,
          appName: 'Telegram Desktop',
          appId: 'Telegram.Test',
          title: 'Тестовый контакт',
          body: 'Проверка мини-баннера и звука Telegram',
          receivedAt: now,
          messengerKind: MessengerKind.telegram,
        ),
      TestNotificationPreset.discord => SystemNotification(
          id: _syntheticId--,
          appName: 'Discord',
          appId: 'Discord.Test',
          title: 'Команда разработки',
          body: 'Проверка уведомления и звука Discord',
          receivedAt: now,
          messengerKind: MessengerKind.discord,
        ),
      TestNotificationPreset.system => SystemNotification(
          id: _syntheticId--,
          appName: 'Top Island',
          appId: 'TopIsland.Test',
          title: 'Тестовое уведомление',
          body: 'Проверка системного баннера и анимации',
          receivedAt: now,
        ),
      TestNotificationPreset.incomingCall => SystemNotification(
          id: _syntheticId--,
          appName: 'Telegram Desktop',
          appId: 'Telegram.TestCall',
          title: 'Алексей (Тест)',
          body: 'Входящий голосовой звонок…',
          receivedAt: now,
          messengerKind: MessengerKind.telegram,
          isIncomingCall: true,
        ),
    };

    final kind = synthetic.messengerKind;
    if (kind != null && !synthetic.isIncomingCall) {
      _unreadByMessenger[kind] = (_unreadByMessenger[kind] ?? 0) + 1;
    }

    _history = List<SystemNotification>.unmodifiable(
      <SystemNotification>[synthetic, ..._history].take(_maxHistory),
    );
    _logger?.info(
      'Тестовое уведомление (${preset.name}): ${synthetic.title} — ${synthetic.body}',
    );
    notifyListeners();

    if (_onTestNotification != null) {
      _onTestNotification(synthetic);
    } else if (synthetic.isIncomingCall) {
      _onIncomingCall(synthetic);
    } else {
      _onNewNotification(synthetic);
    }

    final soundKind = synthetic.isIncomingCall
        ? SoundEffectKind.incomingCall
        : _soundKindFor(synthetic);
    unawaited(
      _soundRepository.play(
        soundKind,
        customPath: _getCustomSoundPath(soundKind),
        loop: synthetic.isIncomingCall,
      ),
    );
  }

  /// Сбрасывает локальный счётчик непрочитанных при открытии мессенджера.
  void markMessengerRead(MessengerKind kind) {
    if ((_unreadByMessenger[kind] ?? 0) == 0) return;
    _unreadByMessenger[kind] = 0;
    notifyListeners();
  }

  /// Останавливает активный рингтон звонка.
  Future<void> stopRingtone() => _soundRepository.stop();

  /// Удаляет одно уведомление из локальной ленты острова.
  void dismissItem(int id) {
    _history = List<SystemNotification>.unmodifiable(
      _history.where((item) => item.id != id),
    );
    notifyListeners();
  }

  /// Очищает всю локальную ленту уведомлений и счётчики.
  void clearAll() {
    if (_history.isEmpty && _unreadByMessenger.isEmpty) return;
    _history = const <SystemNotification>[];
    _unreadByMessenger.clear();
    notifyListeners();
  }

  /// Открывает системные параметры уведомлений Windows.
  Future<void> openSystemSettings() =>
      _repository.openSystemPermissionSettings();

  bool _isMuted(SystemNotification item, Set<String> mutedLower) {
    if (mutedLower.isEmpty) return false;
    final titleLower = item.title.trim().toLowerCase();
    final appLower = item.appName.trim().toLowerCase();
    return mutedLower.contains(titleLower) || mutedLower.contains(appLower);
  }

  SystemNotification? _firstIncomingCall(List<SystemNotification> items) {
    for (final item in items) {
      if (item.isIncomingCall) return item;
    }
    return null;
  }

  void _dispatchIncomingCall(SystemNotification call) {
    if (!_isBannerAllowed()) return;
    _onIncomingCall(call);
    if (_isSoundAllowed()) {
      unawaited(
        _soundRepository.play(
          SoundEffectKind.incomingCall,
          customPath: _getCustomSoundPath(SoundEffectKind.incomingCall),
          loop: true,
        ),
      );
    }
  }

  void _playNotificationSound(SystemNotification notification) {
    if (!_isSoundAllowed()) {
      _logger?.debug(
        'Звук уведомления #${notification.id} пропущен (DND или звуки отключены)',
      );
      return;
    }
    final soundKind = _soundKindFor(notification);
    unawaited(
      _soundRepository.play(
        soundKind,
        customPath: _getCustomSoundPath(soundKind),
        loop: false,
      ),
    );
  }

  SoundEffectKind _soundKindFor(SystemNotification notification) {
    return switch (notification.messengerKind) {
      MessengerKind.telegram => SoundEffectKind.telegramMessage,
      MessengerKind.discord => SoundEffectKind.discordMessage,
      null => SoundEffectKind.systemMessage,
    };
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    unawaited(_soundRepository.stop());
    super.dispose();
  }
}
