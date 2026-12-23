/// Абстракция логгера приложения (DIP — домен и контроллеры не зависят от Talker напрямую).
abstract interface class AppLogger {
  /// Информационное событие жизненного цикла.
  void info(String message);

  /// Отладочное сообщение.
  void debug(String message);

  /// Предупреждение о некритичной проблеме.
  void warning(String message);

  /// Ошибка с необязательным объектом исключения и стектрейсом.
  void error(String message, [Object? exception, StackTrace? stackTrace]);
}
