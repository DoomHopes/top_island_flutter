import 'dart:async';
import 'dart:io';

import 'package:talker_flutter/talker_flutter.dart';

/// Наблюдатель Talker, который последовательно сохраняет логи в файл на диске с авторотацией.
final class FileLogTalkerObserver extends TalkerObserver {
  FileLogTalkerObserver({
    Directory? logDirectory,
    this.fileName = 'app.log',
    this.maxBytes = 1024 * 1024,
  }) : _logDirectory = logDirectory ?? resolveDefaultLogDirectory();

  /// Имя активного файла логов.
  final String fileName;

  /// Максимальный размер файла логов до ротации в `*.prev` (по умолчанию 1 МБ).
  final int maxBytes;

  final Directory _logDirectory;
  Future<void> _writeQueue = Future<void>.value();

  /// Полный путь к активному файлу логов.
  String get logFilePath =>
      '${_logDirectory.path}${Platform.pathSeparator}$fileName';

  /// Возвращает стандартную папку логов `%APPDATA%/TopIslandFlutter/logs`.
  static Directory resolveDefaultLogDirectory() {
    final appData = Platform.environment['APPDATA'];
    if (appData != null && appData.isNotEmpty) {
      return Directory(
        '$appData${Platform.pathSeparator}TopIslandFlutter${Platform.pathSeparator}logs',
      );
    }
    return Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}TopIslandFlutter${Platform.pathSeparator}logs',
    );
  }

  /// Дожидается завершения всех поставленных в очередь операций записи (удобно в тестах).
  Future<void> flush() => _writeQueue;

  @override
  void onLog(TalkerData log) {
    final level = (log.logLevel?.name ?? 'log').toUpperCase();
    final message = log.message?.toString() ?? '';
    _enqueueLine(_formatEntry(log.time, level, message));
  }

  @override
  void onError(TalkerError err) {
    final buffer = StringBuffer()
      ..write(err.message ?? 'Error')
      ..write(' | ${err.error}');
    if (err.stackTrace != null) {
      buffer.write('\n${err.stackTrace}');
    }
    _enqueueLine(_formatEntry(err.time, 'ERROR', buffer.toString()));
  }

  @override
  void onException(TalkerException err) {
    final buffer = StringBuffer()
      ..write(err.message ?? 'Exception')
      ..write(' | ${err.exception}');
    if (err.stackTrace != null) {
      buffer.write('\n${err.stackTrace}');
    }
    _enqueueLine(_formatEntry(err.time, 'EXCEPTION', buffer.toString()));
  }

  void _enqueueLine(String line) {
    _writeQueue = _writeQueue.then((_) => _appendLineSafe(line));
  }

  Future<void> _appendLineSafe(String line) async {
    try {
      if (!await _logDirectory.exists()) {
        await _logDirectory.create(recursive: true);
      }
      final file = File(logFilePath);
      if (await file.exists()) {
        final len = await file.length();
        if (len >= maxBytes) {
          final prev = File('$logFilePath.prev');
          if (await prev.exists()) {
            await prev.delete();
          }
          await file.rename(prev.path);
        }
      }
      await file.writeAsString('$line\n', mode: FileMode.append, flush: true);
    } catch (_) {
      // Логгер не должен прерывать работу приложения при ошибках файловой системы.
    }
  }

  static String _formatEntry(DateTime time, String level, String message) {
    final y = time.year.toString().padLeft(4, '0');
    final mo = time.month.toString().padLeft(2, '0');
    final d = time.day.toString().padLeft(2, '0');
    final h = time.hour.toString().padLeft(2, '0');
    final mi = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    final ms = time.millisecond.toString().padLeft(3, '0');
    return '[$y-$mo-$d $h:$mi:$s.$ms] [$level] $message';
  }
}

