import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talker_flutter/talker_flutter.dart';
import 'package:top_island_flutter/core/logging/file_log_talker_observer.dart';

void main() {
  group('FileLogTalkerObserver', () {
    test('записывает логи и ошибки в файл и выполняет ротацию при превышении лимита',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('top_island_logs_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final observer = FileLogTalkerObserver(
        logDirectory: tempDir,
        maxBytes: 180,
      );
      final talker = Talker(
        observer: observer,
        settings: TalkerSettings(useConsoleLogs: false),
      );

      talker.info('Старт сервиса уведомлений');
      talker.warning('Тестовое предупреждение');
      talker.handle(StateError('Сбой'), StackTrace.empty, 'Ошибка теста');
      await observer.flush();

      final activeFile = File(observer.logFilePath);
      final rotatedFile = File('${observer.logFilePath}.prev');
      expect(await activeFile.exists(), isTrue);

      // Дописываем ещё строку, чтобы гарантированно проверить ротацию.
      talker.info('Запись после превышения лимита размера');
      await observer.flush();

      expect(await rotatedFile.exists(), isTrue);
      final combined =
          '${await rotatedFile.readAsString()}\n${await activeFile.readAsString()}';
      expect(combined, contains('[INFO] Старт сервиса уведомлений'));
      expect(combined, contains('[WARNING] Тестовое предупреждение'));
      expect(combined, contains('[ERROR] Ошибка теста'));
      expect(combined, contains('Запись после превышения лимита размера'));
    });
  });
}

