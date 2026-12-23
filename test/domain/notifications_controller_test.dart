import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/core/result/result.dart';
import 'package:top_island_flutter/data/models/system_notification_dto.dart';
import 'package:top_island_flutter/domain/entities/messenger_alert.dart';
import 'package:top_island_flutter/domain/entities/sound_effect_kind.dart';
import 'package:top_island_flutter/domain/entities/system_notification.dart';
import 'package:top_island_flutter/domain/repositories/sound_repository.dart';
import 'package:top_island_flutter/domain/repositories/system_notification_repository.dart';
import 'package:top_island_flutter/presentation/controllers/notifications_controller.dart';

final class _FakeSystemNotificationRepository
    implements SystemNotificationRepository {
  NotificationAccessStatus status = const NotificationAccessAllowed();
  List<SystemNotification> nextBatch = const <SystemNotification>[];
  bool? lastRemoveFromActionCenter;
  bool? lastOnlyMessengers;

  @override
  Future<Result<NotificationAccessStatus>> checkAccessStatus() async {
    return Success<NotificationAccessStatus>(status);
  }

  @override
  Future<Result<List<SystemNotification>>> pollNotifications({
    required bool removeFromActionCenter,
    required bool onlyMessengers,
  }) async {
    lastRemoveFromActionCenter = removeFromActionCenter;
    lastOnlyMessengers = onlyMessengers;
    return Success<List<SystemNotification>>(nextBatch);
  }

  @override
  Future<Result<void>> openSystemPermissionSettings() async {
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> restoreWindowsBanners() async {
    return const Success<void>(null);
  }
}

final class _FakeSoundRepository implements SoundRepository {
  final List<(SoundEffectKind, bool)> played = <(SoundEffectKind, bool)>[];
  int stopCount = 0;

  @override
  Future<Result<bool>> play(
    SoundEffectKind kind, {
    String? customPath,
    bool loop = false,
  }) async {
    played.add((kind, loop));
    return const Success<bool>(true);
  }

  @override
  Future<Result<void>> stop() async {
    stopCount += 1;
    return const Success<void>(null);
  }

  @override
  Future<Result<String?>> pickCustomWavFile() async {
    return const Success<String?>(null);
  }
}

void main() {
  group('SystemNotificationDto и NotificationsController', () {
    test('DTO парсит статус доступа, обычные сообщения и входящие звонки', () {
      expect(
        SystemNotificationDto.statusFromRaw('allowed'),
        isA<NotificationAccessAllowed>(),
      );
      expect(
        SystemNotificationDto.statusFromRaw('noPackageIdentity'),
        isA<NotificationAccessNeedsMsix>(),
      );

      final items = SystemNotificationDto.listFromChannel(<Object?>[
        <Object?, Object?>{
          'id': 42,
          'appName': 'Telegram Desktop',
          'appId': 'Telegram.TelegramDesktop',
          'title': 'Алексей',
          'body': 'Входящий звонок',
          'receivedAtMs': 1766480000000,
          'messengerKind': 'telegram',
          'isIncomingCall': true,
          'iconBytes': <int>[137, 80, 78, 71],
        },
      ]);

      expect(items.length, 1);
      expect(items.first.id, 42);
      expect(items.first.isIncomingCall, isTrue);
      expect(items.first.messengerKind, MessengerKind.telegram);
      expect(items.first.iconBytes, isNotNull);
      expect(items.first.iconBytes!.length, 4);
    });

    test(
        'фильтрует mutedSenders, считает непрочитанные раздельно, играет нужные звуки и перехватывает звонки',
        () async {
      final repo = _FakeSystemNotificationRepository();
      final soundRepo = _FakeSoundRepository();
      final shownBanners = <SystemNotification>[];
      final shownCalls = <SystemNotification>[];
      var dnd = false;
      final muted = <String>['Новости 24/7'];

      final controller = NotificationsController(
        repository: repo,
        soundRepository: soundRepo,
        shouldRemoveFromActionCenter: () => true,
        onlyMessengers: () => true,
        isBannerAllowed: () => !dnd,
        isSoundAllowed: () => !dnd,
        getMutedSenders: () => muted,
        getCustomSoundPath: (_) => null,
        onNewNotification: shownBanners.add,
        onIncomingCall: shownCalls.add,
      );
      addTearDown(controller.dispose);

      // Замьюченный канал должен полностью отфильтроваться.
      repo.nextBatch = <SystemNotification>[
        SystemNotification(
          id: 10,
          appName: 'Telegram',
          appId: 'tg',
          title: 'Новости 24/7',
          body: 'Спам из замьюченного канала',
          receivedAt: DateTime(2026, 12, 23, 11, 0),
          messengerKind: MessengerKind.telegram,
        ),
        SystemNotification(
          id: 11,
          appName: 'Telegram',
          appId: 'tg',
          title: 'Иван',
          body: 'Привет!',
          receivedAt: DateTime(2026, 12, 23, 11, 1),
          messengerKind: MessengerKind.telegram,
        ),
      ];

      await controller.refreshAccessStatus();
      expect(controller.history.length, 1);
      expect(controller.history.first.title, 'Иван');
      expect(controller.unreadCountFor(MessengerKind.telegram), 1);
      expect(controller.unreadCountFor(MessengerKind.discord), 0);
      expect(shownBanners.length, 1);
      expect(soundRepo.played.last, (SoundEffectKind.telegramMessage, false));

      // Сообщение из Discord играет звук Discord.
      repo.nextBatch = <SystemNotification>[
        SystemNotification(
          id: 12,
          appName: 'Discord',
          appId: 'dc',
          title: 'Команда',
          body: 'Го в войс',
          receivedAt: DateTime(2026, 12, 23, 11, 2),
          messengerKind: MessengerKind.discord,
        ),
      ];
      await controller.pollOnce();
      expect(controller.unreadCountFor(MessengerKind.discord), 1);
      expect(soundRepo.played.last, (SoundEffectKind.discordMessage, false));

      // Входящий звонок вызывает onIncomingCall и зацикленный рингтон.
      repo.nextBatch = <SystemNotification>[
        SystemNotification(
          id: 13,
          appName: 'Discord',
          appId: 'dc',
          title: 'Алексей',
          body: 'Входящий звонок',
          receivedAt: DateTime(2026, 12, 23, 11, 3),
          messengerKind: MessengerKind.discord,
          isIncomingCall: true,
        ),
      ];
      await controller.pollOnce();
      expect(shownCalls.length, 1);
      expect(soundRepo.played.last, (SoundEffectKind.incomingCall, true));

      // Сброс непрочитанных для Telegram.
      controller.markMessengerRead(MessengerKind.telegram);
      expect(controller.unreadCountFor(MessengerKind.telegram), 0);

      // При DND баннер и звук не срабатывают.
      dnd = true;
      repo.nextBatch = <SystemNotification>[
        SystemNotification(
          id: 14,
          appName: 'Telegram',
          appId: 'tg',
          title: 'Иван',
          body: 'Тихое сообщение',
          receivedAt: DateTime(2026, 12, 23, 11, 4),
          messengerKind: MessengerKind.telegram,
        ),
      ];
      final playedBeforeDnd = soundRepo.played.length;
      await controller.pollOnce();
      expect(soundRepo.played.length, playedBeforeDnd);

      // Тестовое уведомление срабатывает даже при включённом DND и играет нужный звук.
      final testPreviews = <SystemNotification>[];
      final testController = NotificationsController(
        repository: repo,
        soundRepository: soundRepo,
        shouldRemoveFromActionCenter: () => true,
        onlyMessengers: () => true,
        isBannerAllowed: () => false,
        isSoundAllowed: () => false,
        getMutedSenders: () => const <String>[],
        getCustomSoundPath: (_) => null,
        onNewNotification: shownBanners.add,
        onIncomingCall: shownCalls.add,
        onTestNotification: testPreviews.add,
      );
      addTearDown(testController.dispose);

      testController.triggerTestNotification(TestNotificationPreset.telegram);
      expect(testController.history.length, 1);
      expect(testController.unreadCountFor(MessengerKind.telegram), 1);
      expect(testPreviews.last.messengerKind, MessengerKind.telegram);
      expect(soundRepo.played.last, (SoundEffectKind.telegramMessage, false));

      testController.triggerTestNotification(TestNotificationPreset.discord);
      expect(testController.unreadCountFor(MessengerKind.discord), 1);
      expect(soundRepo.played.last, (SoundEffectKind.discordMessage, false));

      testController.triggerTestNotification(TestNotificationPreset.system);
      expect(testPreviews.last.messengerKind, isNull);
      expect(soundRepo.played.last, (SoundEffectKind.systemMessage, false));

      testController
          .triggerTestNotification(TestNotificationPreset.incomingCall);
      expect(testPreviews.last.isIncomingCall, isTrue);
      expect(soundRepo.played.last, (SoundEffectKind.incomingCall, true));

      // Discord fallback работает, если не было недавнего системного Toast от Discord,
      // и подавляется, если системный Toast от Discord уже пришёл.
      final fbBanners = <SystemNotification>[];
      final fbSounds = _FakeSoundRepository();
      final fbController = NotificationsController(
        repository: repo,
        soundRepository: fbSounds,
        shouldRemoveFromActionCenter: () => true,
        onlyMessengers: () => false,
        isBannerAllowed: () => true,
        isSoundAllowed: () => true,
        getMutedSenders: () => const <String>[],
        getCustomSoundPath: (_) => null,
        onNewNotification: fbBanners.add,
        onIncomingCall: (_) {},
      );
      addTearDown(fbController.dispose);

      fbController.reportDiscordDirectFallback(
        directCount: 1,
        windowTitle: '(1) Discord',
      );
      expect(fbBanners.length, 1);
      expect(fbBanners.last.messengerKind, MessengerKind.discord);
      expect(fbSounds.played.last, (SoundEffectKind.discordMessage, false));

      // Если пришёл системный Toast от Discord, немедленный fallback пропускается (анти-дубль).
      repo.nextBatch = <SystemNotification>[
        SystemNotification(
          id: 99,
          appName: 'Discord',
          appId: 'com.squirrel.Discord.Discord',
          title: 'Друг',
          body: 'Привет!',
          receivedAt: DateTime.now(),
          messengerKind: MessengerKind.discord,
        ),
      ];
      await fbController.refreshAccessStatus();
      final bannersAfterToast = fbBanners.length;
      fbController.reportDiscordDirectFallback(
        directCount: 2,
        windowTitle: '(2) Discord',
      );
      expect(fbBanners.length, bannersAfterToast);
    });
  });
}
