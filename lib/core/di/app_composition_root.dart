import 'dart:async';

import '../logging/talker_app_logger.dart';
import '../../data/datasources/local_json_storage_datasource.dart';
import '../../data/datasources/windows_native_datasource.dart';
import '../../data/repositories/local_notes_repository.dart';
import '../../data/repositories/local_screen_time_repository.dart';
import '../../data/repositories/local_settings_repository.dart';
import '../../data/repositories/windows_dnd_repository.dart';
import '../../data/repositories/windows_fullscreen_detector_repository.dart';
import '../../data/repositories/windows_media_repository.dart';
import '../../data/repositories/windows_messenger_monitor_repository.dart';
import '../../data/repositories/windows_sound_repository.dart';
import '../../data/repositories/windows_startup_repository.dart';
import '../../data/repositories/windows_system_metrics_repository.dart';
import '../../data/repositories/windows_system_notification_repository.dart';
import '../../data/repositories/windows_window_control_repository.dart';
import '../../presentation/controllers/calendar_controller.dart';
import '../../presentation/controllers/island_shell_controller.dart';
import '../../presentation/controllers/media_controller.dart';
import '../../presentation/controllers/messenger_alert_controller.dart';
import '../../presentation/controllers/notes_controller.dart';
import '../../presentation/controllers/notifications_controller.dart';
import '../../presentation/controllers/screen_time_controller.dart';
import '../../presentation/controllers/settings_controller.dart';
import '../../presentation/controllers/stopwatch_controller.dart';
import '../../presentation/controllers/system_metrics_controller.dart';
import '../../presentation/controllers/timer_controller.dart';

/// Композиционный корень (DI): связывает слои data и presentation через абстракции.
final class AppCompositionRoot {
  AppCompositionRoot._({
    required this.talkerLogger,
    required this.settingsController,
    required this.shellController,
    required this.mediaController,
    required this.timerController,
    required this.stopwatchController,
    required this.calendarController,
    required this.notesController,
    required this.notificationsController,
    required this.systemMetricsController,
    required this.screenTimeController,
    required this.messengerAlertController,
  });

  /// Создаёт граф зависимостей приложения.
  factory AppCompositionRoot.create({
    NativeBridgeDataSource? nativeDataSource,
    JsonStorageDataSource? storageDataSource,
    TalkerAppLogger? logger,
  }) {
    final talkerLogger = logger ??
        TalkerAppLogger(enableFileLogging: storageDataSource == null);
    final native =
        nativeDataSource ?? WindowsNativeDataSource(logger: talkerLogger);
    final storage = storageDataSource ?? LocalJsonStorageDataSource();

    final settingsRepo = LocalSettingsRepository(storage);
    final dndRepo = WindowsDndRepository(native);
    final startupRepo = WindowsStartupRepository(native);
    final soundRepo = WindowsSoundRepository(native);
    final notesRepo = LocalNotesRepository(storage);
    final systemNotifRepo = WindowsSystemNotificationRepository(native);
    final systemMetricsRepo = WindowsSystemMetricsRepository(native);
    final mediaRepo = WindowsMediaRepository(native);
    final windowRepo = WindowsWindowControlRepository(native);
    final fullscreenRepo = WindowsFullscreenDetectorRepository(native);
    final screenTimeRepo = LocalScreenTimeRepository(
      nativeDataSource: native,
      storageDataSource: storage,
    );
    final messengerRepo = WindowsMessengerMonitorRepository(native);

    final settingsController = SettingsController(
      settingsRepository: settingsRepo,
      dndRepository: dndRepo,
      startupRepository: startupRepo,
      soundRepository: soundRepo,
      systemNotificationRepository: systemNotifRepo,
      logger: talkerLogger,
    );

    late final IslandShellController shellController;
    shellController = IslandShellController(
      windowControlRepository: windowRepo,
      fullscreenDetectorRepository: fullscreenRepo,
      isAutoHideEnabled: () => settingsController.settings.autoHideInFullscreen,
      isDoNotDisturbEnabled: () => settingsController.settings.doNotDisturb,
      onStopRingtone: () => unawaited(soundRepo.stop()),
      logger: talkerLogger,
    );

    final mediaController = MediaController(mediaRepo);
    final timerController = TimerController(
      onTimerFinished: shellController.showTimerFinishedAlert,
    );
    final stopwatchController = StopwatchController();
    final calendarController = CalendarController();
    final notesController = NotesController(repository: notesRepo);
    final notificationsController = NotificationsController(
      repository: systemNotifRepo,
      soundRepository: soundRepo,
      shouldRemoveFromActionCenter: () =>
          settingsController.settings.suppressWindowsActionCenter,
      onlyMessengers: () =>
          settingsController.settings.onlyMessengerNotifications,
      isBannerAllowed: () =>
          settingsController.settings.messengerAlertsEnabled &&
          !settingsController.settings.doNotDisturb,
      isSoundAllowed: () =>
          settingsController.settings.soundsEnabled &&
          !settingsController.settings.doNotDisturb,
      getMutedSenders: () => settingsController.settings.mutedSenders,
      getCustomSoundPath: settingsController.customSoundPathFor,
      onNewNotification: shellController.showSystemNotification,
      onIncomingCall: shellController.showIncomingCall,
      onTestNotification: shellController.showTestBanner,
      logger: talkerLogger,
    );
    native.setNotificationSignalHandler(
      () => unawaited(notificationsController.pollOnce(fromSignal: true)),
    );
    final systemMetricsController = SystemMetricsController(systemMetricsRepo);
    final screenTimeController = ScreenTimeController(
      repository: screenTimeRepo,
    );
    final messengerAlertController = MessengerAlertController(
      repository: messengerRepo,
      isAlertsAllowed: () =>
          settingsController.settings.messengerAlertsEnabled &&
          !settingsController.settings.doNotDisturb,
      isSystemListenerActive: () =>
          notificationsController.isSystemListenerActive,
      onNewAlert: shellController.showMessengerAlert,
      onCallWindowDetected: (kind, title) => notificationsController
          .reportWindowIncomingCall(kind: kind, windowTitle: title),
      onDiscordDirectMention: (directCount, title) =>
          notificationsController.reportDiscordDirectFallback(
        directCount: directCount,
        windowTitle: title,
      ),
    );

    return AppCompositionRoot._(
      talkerLogger: talkerLogger,
      settingsController: settingsController,
      shellController: shellController,
      mediaController: mediaController,
      timerController: timerController,
      stopwatchController: stopwatchController,
      calendarController: calendarController,
      notesController: notesController,
      notificationsController: notificationsController,
      systemMetricsController: systemMetricsController,
      screenTimeController: screenTimeController,
      messengerAlertController: messengerAlertController,
    );
  }

  final TalkerAppLogger talkerLogger;
  final SettingsController settingsController;
  final IslandShellController shellController;
  final MediaController mediaController;
  final TimerController timerController;
  final StopwatchController stopwatchController;
  final CalendarController calendarController;
  final NotesController notesController;
  final NotificationsController notificationsController;
  final SystemMetricsController systemMetricsController;
  final ScreenTimeController screenTimeController;
  final MessengerAlertController messengerAlertController;

  /// Инициализирует сохранённые настройки и запускает фоновые сервисы.
  Future<void> initialize() async {
    talkerLogger.info('Запуск Top Island...');
    final logPath = talkerLogger.logFilePath;
    if (logPath != null) {
      talkerLogger.debug('Файл логов: $logPath');
    }
    await settingsController.initialize();
    await notesController.initialize();
    shellController.start();
    mediaController.startPolling();
    systemMetricsController.startPolling();
    unawaited(notificationsController.initialize());
    unawaited(screenTimeController.start());
    messengerAlertController.startPolling();
    talkerLogger.info('Все сервисы Top Island инициализированы');
  }

  /// Корректно освобождает все контроллеры и таймеры.
  void dispose() {
    messengerAlertController.dispose();
    screenTimeController.dispose();
    systemMetricsController.dispose();
    notificationsController.dispose();
    notesController.dispose();
    calendarController.dispose();
    stopwatchController.dispose();
    timerController.dispose();
    mediaController.dispose();
    shellController.dispose();
    settingsController.dispose();
  }
}

