import 'dart:io';

import 'package:talker_flutter/talker_flutter.dart';

import 'app_logger.dart';
import 'file_log_talker_observer.dart';

/// Реализация [AppLogger] поверх `talker_flutter` с опциональной записью в файл.
final class TalkerAppLogger implements AppLogger {
  TalkerAppLogger({
    Talker? talker,
    bool enableFileLogging = true,
    Directory? logDirectory,
  }) : this._internal(
          talker: talker,
          fileObserver: enableFileLogging && talker == null
              ? FileLogTalkerObserver(logDirectory: logDirectory)
              : null,
        );

  TalkerAppLogger._internal({
    Talker? talker,
    FileLogTalkerObserver? fileObserver,
  })  : _fileObserver = fileObserver,
        _talker = talker ??
            TalkerFlutter.init(
              observer: fileObserver,
              settings: TalkerSettings(
                maxHistoryItems: 500,
              ),
            );

  final Talker _talker;
  final FileLogTalkerObserver? _fileObserver;

  /// Экземпляр [Talker] для передачи в `TalkerScreen` на слое представления.
  Talker get talker => _talker;

  /// Путь к файлу логов на диске, если файловое логирование включено.
  String? get logFilePath => _fileObserver?.logFilePath;

  @override
  void info(String message) => _talker.info(message);

  @override
  void debug(String message) => _talker.debug(message);

  @override
  void warning(String message) => _talker.warning(message);

  @override
  void error(String message, [Object? exception, StackTrace? stackTrace]) {
    if (exception != null) {
      _talker.handle(exception, stackTrace, message);
    } else {
      _talker.error(message);
    }
  }
}
