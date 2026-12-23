import 'package:talker_flutter/talker_flutter.dart';

import 'app_logger.dart';

/// Реализация [AppLogger] поверх `talker_flutter`.
final class TalkerAppLogger implements AppLogger {
  TalkerAppLogger({Talker? talker})
      : _talker = talker ??
            TalkerFlutter.init(
              settings: TalkerSettings(
                maxHistoryItems: 500,
              ),
            );

  final Talker _talker;

  /// Экземпляр [Talker] для передачи в `TalkerScreen` на слое представления.
  Talker get talker => _talker;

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
