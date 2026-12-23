import 'package:meta/meta.dart';

/// Информация об активном окне операционной системы в текущий момент.
@immutable
final class ActiveAppSnapshot {
  const ActiveAppSnapshot({
    required this.processName,
    required this.displayName,
    required this.windowTitle,
  });

  /// Имя процесса без расширения (например, `Code`, `chrome`, `Telegram`).
  final String processName;

  /// Отображаемое имя приложения для пользователя.
  final String displayName;

  /// Заголовок активного окна.
  final String windowTitle;
}

/// Запись экранного времени для одного приложения за день.
@immutable
final class AppUsageEntry {
  const AppUsageEntry({
    required this.processName,
    required this.displayName,
    required this.duration,
    required this.share,
  });

  /// Идентификатор процесса.
  final String processName;

  /// Читаемое имя приложения.
  final String displayName;

  /// Накопленное время за день.
  final Duration duration;

  /// Доля от общего времени дня (`0.0..1.0`).
  final double share;
}

/// Сводка экранного времени за календарный день.
@immutable
final class DailyUsageSummary {
  DailyUsageSummary({
    required this.dateKey,
    required this.totalDuration,
    required List<AppUsageEntry> entries,
  }) : _entries = List<AppUsageEntry>.unmodifiable(entries);

  /// Пустая сводка для указанного дня.
  factory DailyUsageSummary.empty(String dateKey) {
    return DailyUsageSummary(
      dateKey: dateKey,
      totalDuration: Duration.zero,
      entries: const <AppUsageEntry>[],
    );
  }

  /// Ключ даты `YYYY-MM-DD`.
  final String dateKey;

  /// Суммарное экранное время за день.
  final Duration totalDuration;

  final List<AppUsageEntry> _entries;

  /// Отсортированный по убыванию неизменяемый список приложений.
  List<AppUsageEntry> get entries => _entries;
}

