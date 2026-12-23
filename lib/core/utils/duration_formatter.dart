/// Утилиты форматирования длительностей и времени на русском языке.
abstract final class DurationFormatter {
  /// Форматирует длительность в `HH:MM:SS` или `MM:SS`.
  static String formatClock(Duration duration, {bool forceHours = false}) {
    final safeSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final hours = safeSeconds ~/ 3600;
    final minutes = (safeSeconds % 3600) ~/ 60;
    final seconds = safeSeconds % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (forceHours || hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Форматирует длительность секундомера в `MM:SS.d` (или `HH:MM:SS.d`).
  static String formatStopwatch(Duration duration) {
    final safeMs = duration.inMilliseconds < 0 ? 0 : duration.inMilliseconds;
    final totalSeconds = safeMs ~/ 1000;
    final tenths = (safeMs % 1000) ~/ 100;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final hh = hours.toString().padLeft(2, '0');
      return '$hh:$mm:$ss.$tenths';
    }
    return '$mm:$ss.$tenths';
  }

  /// Форматирует экранное время в человекочитаемый вид (`1 ч 24 мин`, `12 мин`, `45 с`).
  static String formatHumanReadable(Duration duration) {
    final safeSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final hours = safeSeconds ~/ 3600;
    final minutes = (safeSeconds % 3600) ~/ 60;
    final seconds = safeSeconds % 60;

    if (hours > 0) {
      return minutes > 0 ? '$hours ч $minutes мин' : '$hours ч';
    }
    if (minutes > 0) {
      return '$minutes мин';
    }
    return '$seconds с';
  }

  /// Форматирует дату в ISO-ключ дня `YYYY-MM-DD`.
  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

