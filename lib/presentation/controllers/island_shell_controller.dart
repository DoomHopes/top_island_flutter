import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/logging/app_logger.dart';
import '../../domain/entities/messenger_alert.dart';
import '../../domain/entities/system_notification.dart';
import '../../domain/repositories/fullscreen_detector_repository.dart';
import '../../domain/repositories/window_control_repository.dart';

/// Вкладки раскрытого динамического острова.
enum IslandTab {
  home,
  calendar,
  timer,
  notifications,
  notes,
  screenTime,
  themes,
}

/// Состояние всплывающего баннера острова (уведомление, мессенджер или таймер).
@immutable
sealed class IslandBanner {
  const IslandBanner();
}

/// Баннер нового сообщения из Telegram или Discord (через мониторинг окон).
@immutable
final class MessengerIslandBanner extends IslandBanner {
  const MessengerIslandBanner(this.alert);

  final MessengerAlert alert;
}

/// Баннер перехваченного системного уведомления Windows с текстом сообщения.
@immutable
final class SystemNotificationBanner extends IslandBanner {
  const SystemNotificationBanner(this.notification);

  final SystemNotification notification;
}

/// Баннер входящего голосового/видеозвонка Telegram или Discord.
@immutable
final class IncomingCallBanner extends IslandBanner {
  const IncomingCallBanner(this.call);

  final SystemNotification call;
}

/// Баннер завершения таймера обратного отсчёта.
@immutable
final class TimerFinishedBanner extends IslandBanner {
  const TimerFinishedBanner();
}

/// Контроллер оболочки острова: раскрытие/сворачивание, вкладки, баннеры и автоскрытие в играх.
final class IslandShellController extends ChangeNotifier {
  IslandShellController({
    required this._windowControlRepository,
    required this._fullscreenDetectorRepository,
    required this._isAutoHideEnabled,
    required this._isDoNotDisturbEnabled,
    this._onStopRingtone,
    this._logger,
  });

  final WindowControlRepository _windowControlRepository;
  final FullscreenDetectorRepository _fullscreenDetectorRepository;
  final bool Function() _isAutoHideEnabled;
  final bool Function() _isDoNotDisturbEnabled;
  final VoidCallback? _onStopRingtone;
  final AppLogger? _logger;

  static const List<IslandTab> _tabOrder = <IslandTab>[
    IslandTab.home,
    IslandTab.calendar,
    IslandTab.timer,
    IslandTab.notifications,
    IslandTab.notes,
    IslandTab.screenTime,
    IslandTab.themes,
  ];

  bool _isExpanded = false;
  bool _isLogsOpen = false;
  bool _isTestNotificationBarOpen = false;
  bool _isHiddenByFullscreen = false;
  IslandTab _activeTab = IslandTab.home;
  int _tabSlideDirection = 1;
  bool _isStopwatchSubtab = false;
  IslandBanner? _activeBanner;
  Duration _bannerDuration = const Duration(seconds: 5);
  int _bannerSequence = 0;
  DateTime _now = DateTime.now();

  Timer? _clockTimer;
  Timer? _fullscreenTimer;
  Timer? _collapseDebounce;
  Timer? _bannerAutoDismissTimer;
  DateTime? _suppressHoverExpandUntil;
  bool _checkingFullscreen = false;
  bool _disposed = false;

  String _lastRectSignature = '';

  /// Раскрыт ли остров.
  bool get isExpanded => _isExpanded || _isLogsOpen;

  /// Открыта ли встроенная панель выбора тестового уведомления.
  bool get isTestNotificationBarOpen => _isTestNotificationBarOpen;

  /// Переключает видимость встроенной панели тестовых уведомлений.
  void toggleTestNotificationBar() {
    _isTestNotificationBarOpen = !_isTestNotificationBarOpen;
    notifyListeners();
  }

  /// Открыта ли страница логов Talker.
  bool get isLogsOpen => _isLogsOpen;

  /// Открывает страницу логов Talker и удерживает остров раскрытым.
  void openLogs() {
    _collapseDebounce?.cancel();
    _isLogsOpen = true;
    _isExpanded = true;
    _logger?.debug('Открыт экран логов Talker');
    notifyListeners();
  }

  /// Закрывает страницу логов Talker и возвращает в настройки.
  void closeLogs() {
    if (!_isLogsOpen) return;
    _isLogsOpen = false;
    notifyListeners();
  }

  /// Скрыт ли остров из-за полноэкранного приложения / игры.
  bool get isHiddenByFullscreen => _isHiddenByFullscreen;

  /// Текущая активная вкладка раскрытого острова.
  IslandTab get activeTab => _activeTab;

  /// Направление горизонтальной анимации при смене вкладки (`+1` вправо, `-1` влево).
  int get tabSlideDirection => _tabSlideDirection;

  /// Длительность показа текущего баннера уведомления.
  Duration get bannerDuration => _bannerDuration;

  /// Счётчик показанных баннеров (используется как ключ для перезапуска анимации).
  int get bannerSequence => _bannerSequence;

  /// Открыт ли подрежим секундомера на вкладке таймера.
  bool get isStopwatchSubtab => _isStopwatchSubtab;

  /// Переключает подрежим таймера/секундомера.
  void setStopwatchSubtab(bool value) {
    if (_isStopwatchSubtab == value) return;
    _isStopwatchSubtab = value;
    notifyListeners();
  }

  /// Активный всплывающий баннер (если есть).
  IslandBanner? get activeBanner => _activeBanner;

  /// Текущее время для часов (обновляется раз в секунду).
  DateTime get now => _now;

  /// Запускает тикер часов и проверку полноэкранного режима.
  void start() {
    _clockTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });

    _fullscreenTimer ??= Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => unawaited(_checkFullscreenState()),
    );
  }

  /// Раскрывает остров при наведении или клике.
  void expand({bool force = false}) {
    if (!force &&
        _suppressHoverExpandUntil != null &&
        DateTime.now().isBefore(_suppressHoverExpandUntil!)) {
      return;
    }
    _collapseDebounce?.cancel();
    if (_isExpanded) return;
    _isExpanded = true;
    notifyListeners();
  }

  /// Планирует сворачивание острова после ухода курсора (не сворачивает при открытых логах).
  void scheduleCollapse() {
    if (_isLogsOpen) return;
    _collapseDebounce?.cancel();
    _collapseDebounce = Timer(const Duration(milliseconds: 280), () {
      if (_disposed || !_isExpanded || _isLogsOpen) return;
      _isExpanded = false;
      _isTestNotificationBarOpen = false;
      notifyListeners();
    });
  }

  /// Переключает активную вкладку раскрытого острова и сохраняет направление перехода.
  void selectTab(IslandTab tab) {
    if (_activeTab == tab) return;
    final oldIdx = _tabOrder.indexOf(_activeTab);
    final newIdx = _tabOrder.indexOf(tab);
    _tabSlideDirection = newIdx >= oldIdx ? 1 : -1;
    _activeTab = tab;
    _isTestNotificationBarOpen = false;
    notifyListeners();
  }

  /// Показывает всплывающий баннер от мессенджера (если не активен DND).
  void showMessengerAlert(MessengerAlert alert) {
    if (_isDoNotDisturbEnabled() || _isHiddenByFullscreen) return;
    _showBanner(MessengerIslandBanner(alert));
  }

  /// Показывает компактный «прыгающий» баннер системного уведомления Windows.
  void showSystemNotification(SystemNotification notification) {
    if (_isDoNotDisturbEnabled() || _isHiddenByFullscreen) return;
    if (notification.isIncomingCall) {
      showIncomingCall(notification);
      return;
    }
    _showBanner(
      SystemNotificationBanner(notification),
      duration: const Duration(milliseconds: 4500),
    );
  }

  /// Показывает приоритетный баннер входящего звонка Telegram / Discord (30 сек).
  void showIncomingCall(SystemNotification call) {
    if (_isDoNotDisturbEnabled() || _isHiddenByFullscreen) return;
    _showBanner(
      IncomingCallBanner(call),
      duration: const Duration(seconds: 30),
    );
  }

  /// Сворачивает остров и показывает тестовый баннер (игнорирует DND для проверки UI).
  void showTestBanner(SystemNotification notification) {
    if (_isHiddenByFullscreen) return;
    _collapseDebounce?.cancel();
    _isLogsOpen = false;
    _isTestNotificationBarOpen = false;
    _isExpanded = false;
    _suppressHoverExpandUntil = DateTime.now().add(
      const Duration(milliseconds: 750),
    );
    if (notification.isIncomingCall) {
      _showBanner(
        IncomingCallBanner(notification),
        duration: const Duration(seconds: 15),
      );
      return;
    }
    _showBanner(
      SystemNotificationBanner(notification),
      duration: const Duration(milliseconds: 4500),
    );
  }

  /// Показывает баннер завершения таймера и проигрывает системный звук (если не DND).
  void showTimerFinishedAlert() {
    if (_isDoNotDisturbEnabled()) return;
    unawaited(_windowControlRepository.playAlertSound());
    _showBanner(
      const TimerFinishedBanner(),
      duration: const Duration(seconds: 7),
    );
  }

  /// Обрабатывает клик по баннеру (открытие приложения или нужной вкладки).
  Future<void> handleBannerTap() async {
    final banner = _activeBanner;
    dismissBanner();
    switch (banner) {
      case MessengerIslandBanner(:final alert):
        await _windowControlRepository.openOrFocusMessenger(
          alert.kind,
          hwnd: alert.hwnd,
        );
      case IncomingCallBanner(:final call):
        final kind = call.messengerKind;
        if (kind != null) {
          await _windowControlRepository.openOrFocusMessenger(kind);
        }
      case SystemNotificationBanner(:final notification):
        final kind = notification.messengerKind;
        if (kind != null) {
          await _windowControlRepository.openOrFocusMessenger(kind);
        } else {
          _activeTab = IslandTab.notifications;
          _isExpanded = true;
          notifyListeners();
        }
      case TimerFinishedBanner():
        _activeTab = IslandTab.timer;
        _isExpanded = true;
        notifyListeners();
      case null:
        break;
    }
  }

  /// Скрывает активный баннер и останавливает рингтон (если шёл звонок).
  void dismissBanner() {
    _bannerAutoDismissTimer?.cancel();
    if (_activeBanner is IncomingCallBanner) {
      _onStopRingtone?.call();
    }
    if (_activeBanner == null) return;
    _activeBanner = null;
    notifyListeners();
  }

  /// Синхронизирует интерактивный прямоугольник пилюли с Win32-окном для click-through.
  Future<void> syncInteractiveRect({
    required double left,
    required double top,
    required double width,
    required double height,
    required double cornerRadius,
  }) async {
    final signature =
        '${left.round()}_${top.round()}_${width.round()}_${height.round()}_${cornerRadius.round()}';
    if (signature == _lastRectSignature) return;
    _lastRectSignature = signature;
    await _windowControlRepository.setInteractiveRect(
      left: left,
      top: top,
      width: width,
      height: height,
      cornerRadius: cornerRadius,
    );
  }

  /// Переводит фокус Windows на стороннее окно по его `HWND`.
  Future<void> focusExternalWindow(int hwnd) =>
      _windowControlRepository.focusWindow(hwnd);

  /// Разворачивает или запускает Telegram / Discord (включая свёрнутые в трей).
  Future<void> openOrFocusMessenger(MessengerKind kind, {int? hwnd}) =>
      _windowControlRepository.openOrFocusMessenger(kind, hwnd: hwnd);

  /// Завершает приложение.
  Future<void> quit() => _windowControlRepository.quitApplication();

  void _showBanner(
    IslandBanner banner, {
    Duration duration = const Duration(seconds: 5),
  }) {
    _bannerAutoDismissTimer?.cancel();
    _activeBanner = banner;
    _bannerDuration = duration;
    _bannerSequence += 1;
    notifyListeners();
    _bannerAutoDismissTimer = Timer(duration, dismissBanner);
  }

  Future<void> _checkFullscreenState() async {
    if (_checkingFullscreen || _disposed) return;
    _checkingFullscreen = true;
    try {
      final shouldAutoHide = _isAutoHideEnabled();
      var shouldHide = false;
      if (shouldAutoHide) {
        final result = await _fullscreenDetectorRepository.isFullscreenActive();
        shouldHide = result.valueOrNull ?? false;
      }

      if (!_disposed && shouldHide != _isHiddenByFullscreen) {
        _isHiddenByFullscreen = shouldHide;
        _logger?.info(
          shouldHide
              ? 'Обнаружен полноэкранный режим — остров скрыт'
              : 'Выход из полноэкранного режима — остров показан',
        );
        if (shouldHide) {
          _isExpanded = false;
          _activeBanner = null;
        }
        await _windowControlRepository.setWindowVisible(!shouldHide);
        notifyListeners();
      }
    } finally {
      _checkingFullscreen = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _clockTimer?.cancel();
    _fullscreenTimer?.cancel();
    _collapseDebounce?.cancel();
    _bannerAutoDismissTimer?.cancel();
    super.dispose();
  }
}
