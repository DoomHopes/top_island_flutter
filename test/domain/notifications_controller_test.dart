import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/core/result/result.dart';
import 'package:top_island_flutter/data/models/system_notification_dto.dart';
import 'package:top_island_flutter/domain/entities/messenger_alert.dart';
import 'package:top_island_flutter/domain/entities/system_notification.dart';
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
}

void main() {
  group('SystemNotificationDto и NotificationsController', () {
    test('DTO парсит статус доступа и список уведомлений', () {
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
          'body': 'Привет! Проверяем остров',
          'receivedAtMs': 1766480000000,
          'messengerKind': 'telegram',
        },
      ]);

      expect(items.length, 1);
      expect(items.first.id, 42);
      expect(items.first.title, 'Алексей');
      expect(items.first.body, 'Привет! Проверяем остров');
      expect(items.first.messengerKind, MessengerKind.telegram);
    });

    test('контроллер дедуплицирует уведомления, передаёт флаг очистки и уважает DND',
        () async {
      final repo = _FakeSystemNotificationRepository();
      final shownBanners = <SystemNotification>[];
      var dnd = false;

      final controller = NotificationsController(
        repository: repo,
        shouldRemoveFromActionCenter: () => true,
        onlyMessengers: () => false,
        isBannerAllowed: () => !dnd,
        onNewNotification: shownBanners.add,
      );
      addTearDown(controller.dispose);

      final n1 = SystemNotification(
        id: 1,
        appName: 'Telegram',
        appId: 'tg',
        title: 'Чат',
        body: 'Сообщение 1',
        receivedAt: DateTime(2026, 12, 23, 11, 0),
        messengerKind: MessengerKind.telegram,
      );
      repo.nextBatch = <SystemNotification>[n1];

      await controller.refreshAccessStatus();
      expect(controller.history.length, 1);
      expect(shownBanners.length, 1);
      expect(repo.lastRemoveFromActionCenter, isTrue);

      // Повторный опрос с тем же id не дублирует запись и баннер.
      await controller.pollOnce();
      expect(controller.history.length, 1);
      expect(shownBanners.length, 1);

      // При включённом DND запись попадает в ленту, но всплывающий баннер не показывается.
      dnd = true;
      repo.nextBatch = <SystemNotification>[
        SystemNotification(
          id: 2,
          appName: 'Discord',
          appId: 'dc',
          title: 'Сервер',
          body: 'Новое упоминание',
          receivedAt: DateTime(2026, 12, 23, 11, 1),
          messengerKind: MessengerKind.discord,
        ),
      ];
      await controller.pollOnce();
      expect(controller.history.length, 2);
      expect(shownBanners.length, 1);

      controller.clearAll();
      expect(controller.history, isEmpty);
    });
  });
}

