import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/core/di/app_composition_root.dart';
import 'package:top_island_flutter/core/result/result.dart';
import 'package:top_island_flutter/data/datasources/local_json_storage_datasource.dart';
import 'package:top_island_flutter/data/datasources/windows_native_datasource.dart';
import 'package:top_island_flutter/domain/entities/island_theme_config.dart';
import 'package:top_island_flutter/main.dart';
import 'package:top_island_flutter/presentation/controllers/island_shell_controller.dart';

final class _FakeNativeDataSource implements NativeBridgeDataSource {
  final List<String> invokedMethods = <String>[];

  @override
  void setNotificationSignalHandler(VoidCallback? handler) {}

  @override
  Future<Result<T?>> invoke<T>(String method, [Object? arguments]) async {
    invokedMethods.add(method);
    if (method == 'setRunOnStartup' ||
        method == 'setSystemDnd' ||
        method == 'openOrFocusApp' ||
        method == 'playSoundEffect') {
      return Success<T?>(true as T?);
    }
    if (method == 'getNotificationAccessStatus') {
      return Success<T?>('allowed' as T?);
    }
    return const Success<Never?>(null) as Result<T?>;
  }
}

final class _InMemoryStorageDataSource implements JsonStorageDataSource {
  final Map<String, Map<String, Object?>> _files =
      <String, Map<String, Object?>>{};

  @override
  Future<Result<Map<String, Object?>?>> readJson(String fileName) async {
    return Success<Map<String, Object?>?>(_files[fileName]);
  }

  @override
  Future<Result<void>> writeJson(
    String fileName,
    Map<String, Object?> payload,
  ) async {
    _files[fileName] = Map<String, Object?>.from(payload);
    return const Success<void>(null);
  }
}

void main() {
  testWidgets('переключение вкладок, DND одним кликом и смена темы',
      (tester) async {
    tester.view.physicalSize = const Size(560, 440);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fakeNative = _FakeNativeDataSource();
    final fakeStorage = _InMemoryStorageDataSource();
    final root = AppCompositionRoot.create(
      nativeDataSource: fakeNative,
      storageDataSource: fakeStorage,
    );
    addTearDown(root.dispose);

    await root.settingsController.initialize();
    root.shellController.expand();

    await tester.pumpWidget(TopIslandApp(root: root));
    await tester.pumpAndSettle();

    // Вкладка «Заметки» скрыта из верхней панели.
    expect(find.byIcon(Icons.sticky_note_2_rounded), findsNothing);

    // На главном экране отображаются индикаторы CPU, RAM и GPU.
    expect(find.text('CPU'), findsOneWidget);
    expect(find.text('RAM'), findsOneWidget);
    expect(find.text('GPU'), findsOneWidget);

    // Нажатие на Telegram на главном экране вызывает openOrFocusApp.
    await tester.tap(find.text('Telegram'));
    await tester.pumpAndSettle();
    expect(fakeNative.invokedMethods, contains('openOrFocusApp'));

    // Проверяем переключение DND одним кликом.
    expect(root.settingsController.settings.doNotDisturb, isFalse);
    await tester.tap(find.text('DND'));
    await tester.pumpAndSettle();
    expect(root.settingsController.settings.doNotDisturb, isTrue);
    expect(fakeNative.invokedMethods, contains('setSystemDnd'));

    // Переходим на вкладку Календарь (локальный, без Google).
    root.shellController.selectTab(IslandTab.calendar);
    await tester.pumpAndSettle();
    expect(find.text('Пн'), findsOneWidget);
    expect(find.text('Вс'), findsOneWidget);

    // Переходим на вкладку Таймер и проверяем пресеты + Секундомер.
    root.shellController.selectTab(IslandTab.timer);
    await tester.pumpAndSettle();
    expect(find.text('Таймер'), findsWidgets);
    expect(find.text('Секундомер'), findsOneWidget);

    await tester.tap(find.text('Секундомер'));
    await tester.pumpAndSettle();
    expect(find.text('Круг'), findsOneWidget);

    // Переходим на вкладку Уведомления и проверяем кнопку «Тест».
    await root.notificationsController.refreshAccessStatus();
    root.shellController.selectTab(IslandTab.notifications);
    await tester.pumpAndSettle();
    expect(find.text('Уведомления (0)'), findsOneWidget);

    await tester.tap(find.text('Тест'));
    await tester.pumpAndSettle();
    // Встроенная панель не должна вызывать сворачивание острова.
    expect(root.shellController.isExpanded, isTrue);
    expect(root.shellController.isTestNotificationBarOpen, isTrue);
    expect(find.text('Система'), findsOneWidget);
    expect(find.text('Звонок'), findsOneWidget);

    await tester.tap(find.text('Telegram'));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 250));
    expect(root.notificationsController.count, 1);
    expect(root.shellController.isExpanded, isFalse);
    expect(find.text('Тестовый контакт'), findsOneWidget);
    expect(fakeNative.invokedMethods, contains('playSoundEffect'));
    expect(tester.takeException(), isNull);

    // Сбрасываем тестовый баннер и снова раскрываем остров.
    root.shellController.dismissBanner();
    root.shellController.expand(force: true);
    await tester.pumpAndSettle();

    // Переходим на вкладку Темы, меняем пресет и включаем автозапуск.
    root.shellController.selectTab(IslandTab.themes);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Океан'));
    await tester.pumpAndSettle();
    expect(
      root.settingsController.settings.themeConfig.preset,
      IslandThemePreset.deepOcean,
    );

    await root.settingsController.setRunOnStartup(true);
    expect(root.settingsController.settings.runOnStartup, isTrue);
    expect(fakeNative.invokedMethods, contains('setRunOnStartup'));

    // Проверяем переход на экран логов Talker по кнопке терминала в верхней панели.
    await tester.tap(find.byIcon(Icons.terminal_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Логи Talker'), findsOneWidget);
    await tester.tap(find.text('Назад'));
    await tester.pumpAndSettle();
    expect(root.shellController.isLogsOpen, isFalse);

    // Проверяем плавное сворачивание без RenderFlex overflow на промежуточных кадрах.
    root.shellController.scheduleCollapse();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    expect(root.shellController.isExpanded, isFalse);
    // Когда ничего не проигрывается, в свёрнутой пилюле выводится только время (без 'Top Island').
    expect(find.text('Top Island'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
