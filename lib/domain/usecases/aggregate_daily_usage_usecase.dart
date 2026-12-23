import '../entities/app_usage_summary.dart';

/// Юзкейс агрегации экранного времени за день с сортировкой и расчётом долей.
final class AggregateDailyUsageUseCase {
  const AggregateDailyUsageUseCase();

  static const Map<String, String> _friendlyNames = <String, String>{
    'chrome': 'Google Chrome',
    'msedge': 'Microsoft Edge',
    'firefox': 'Firefox',
    'opera': 'Opera',
    'brave': 'Brave',
    'code': 'VS Code',
    'devenv': 'Visual Studio',
    'telegram': 'Telegram',
    'ayugram': 'AyuGram',
    'discord': 'Discord',
    'vesktop': 'Vesktop',
    'spotify': 'Spotify',
    'explorer': 'Проводник',
    'windowsterminal': 'Терминал Windows',
    'powershell': 'PowerShell',
    'steam': 'Steam',
    'notion': 'Notion',
    'obsidian': 'Obsidian',
    'figma': 'Figma',
    'yandex': 'Яндекс Браузер',
  };

  /// Формирует отсортированную сводку дня из словаря `processName -> seconds`.
  DailyUsageSummary execute({
    required String dateKey,
    required Map<String, int> secondsByProcess,
    int maxEntries = 8,
  }) {
    final validPairs = secondsByProcess.entries
        .where((e) => e.key.trim().isNotEmpty && e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (validPairs.isEmpty) {
      return DailyUsageSummary.empty(dateKey);
    }

    final totalSeconds = validPairs.fold<int>(0, (sum, e) => sum + e.value);
    final limited = validPairs.take(maxEntries);

    final entries = limited
        .map(
          (entry) => AppUsageEntry(
            processName: entry.key,
            displayName: resolveDisplayName(entry.key),
            duration: Duration(seconds: entry.value),
            share: totalSeconds > 0 ? entry.value / totalSeconds : 0.0,
          ),
        )
        .toList(growable: false);

    return DailyUsageSummary(
      dateKey: dateKey,
      totalDuration: Duration(seconds: totalSeconds),
      entries: entries,
    );
  }

  /// Возвращает читаемое название приложения по имени процесса.
  static String resolveDisplayName(String processName) {
    final normalized = processName.trim();
    if (normalized.isEmpty) {
      return 'Неизвестно';
    }
    final lower = normalized.toLowerCase();
    final mapped = _friendlyNames[lower];
    if (mapped != null) {
      return mapped;
    }
    if (normalized.length == 1) {
      return normalized.toUpperCase();
    }
    return normalized[0].toUpperCase() + normalized.substring(1);
  }
}

