import 'package:material_ui/material_ui.dart';

import '../../domain/entities/island_theme_config.dart';

/// Полная цветовая палитра для отрисовки острова и всех его вкладок.
@immutable
final class IslandPalette {
  const IslandPalette({
    required this.name,
    required this.background,
    required this.surface,
    required this.border,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.danger,
    required this.isLight,
  });

  final String name;
  final Color background;
  final Color surface;
  final Color border;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color warning;
  final Color danger;
  final bool isLight;

  /// Применяет настроенную прозрачность и пользовательский акцентный цвет.
  IslandPalette applyConfig(IslandThemeConfig config) {
    final resolvedAccent = config.customAccentArgb != null
        ? Color(config.customAccentArgb!)
        : accent;
    return IslandPalette(
      name: name,
      background: background.withValues(alpha: config.opacity),
      surface: surface,
      border: border,
      accent: resolvedAccent,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      textMuted: textMuted,
      success: success,
      warning: warning,
      danger: danger,
      isLight: isLight,
    );
  }
}

/// Каталог встроенных тем оформления и доступных акцентных цветов.
abstract final class IslandThemePresets {
  /// Доступные быстрые акцентные цвета для кастомизации.
  static const List<Color> accentSwatches = <Color>[
    Color(0xFF4F8CFF),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
  ];

  /// Возвращает базовую палитру для выбранного пресета.
  static IslandPalette byPreset(IslandThemePreset preset) {
    return switch (preset) {
      IslandThemePreset.obsidianDark => const IslandPalette(
          name: 'Obsidian',
          background: Color(0xFF0D0F14),
          surface: Color(0x18FFFFFF),
          border: Color(0x28FFFFFF),
          accent: Color(0xFF4F8CFF),
          textPrimary: Color(0xFFF8FAFC),
          textSecondary: Color(0xFFB4BDCB),
          textMuted: Color(0xFF6B7280),
          success: Color(0xFF22C55E),
          warning: Color(0xFFF59E0B),
          danger: Color(0xFFEF4444),
          isLight: false,
        ),
      IslandThemePreset.frostedLight => const IslandPalette(
          name: 'Светлая',
          background: Color(0xFFF4F6FA),
          surface: Color(0x140F172A),
          border: Color(0x220F172A),
          accent: Color(0xFF2563EB),
          textPrimary: Color(0xFF0F172A),
          textSecondary: Color(0xFF475569),
          textMuted: Color(0xFF94A3B8),
          success: Color(0xFF16A34A),
          warning: Color(0xFFD97706),
          danger: Color(0xFFDC2626),
          isLight: true,
        ),
      IslandThemePreset.midnightPurple => const IslandPalette(
          name: 'Полночь',
          background: Color(0xFF140F24),
          surface: Color(0x22A855F7),
          border: Color(0x38C084FC),
          accent: Color(0xFFA855F7),
          textPrimary: Color(0xFFF5F3FF),
          textSecondary: Color(0xFFC4B5FD),
          textMuted: Color(0xFF7C6CA6),
          success: Color(0xFF34D399),
          warning: Color(0xFFFBBF24),
          danger: Color(0xFFF87171),
          isLight: false,
        ),
      IslandThemePreset.deepOcean => const IslandPalette(
          name: 'Океан',
          background: Color(0xFF081A28),
          surface: Color(0x200EA5E9),
          border: Color(0x3638BDF8),
          accent: Color(0xFF38BDF8),
          textPrimary: Color(0xFFF0F9FF),
          textSecondary: Color(0xFF93C5FD),
          textMuted: Color(0xFF5B84A2),
          success: Color(0xFF2DD4BF),
          warning: Color(0xFFFBBF24),
          danger: Color(0xFFFB7185),
          isLight: false,
        ),
      IslandThemePreset.emeraldForest => const IslandPalette(
          name: 'Изумруд',
          background: Color(0xFF0A1B16),
          surface: Color(0x2010B981),
          border: Color(0x3434D399),
          accent: Color(0xFF10B981),
          textPrimary: Color(0xFFECFDF5),
          textSecondary: Color(0xFFA7F3D0),
          textMuted: Color(0xFF5E8F7C),
          success: Color(0xFF4ADE80),
          warning: Color(0xFFF59E0B),
          danger: Color(0xFFF87171),
          isLight: false,
        ),
      IslandThemePreset.sunsetAmber => const IslandPalette(
          name: 'Закат',
          background: Color(0xFF1D120E),
          surface: Color(0x22F59E0B),
          border: Color(0x36FBBF24),
          accent: Color(0xFFF59E0B),
          textPrimary: Color(0xFFFFFBEB),
          textSecondary: Color(0xFFFDE68A),
          textMuted: Color(0xFF9E7B56),
          success: Color(0xFF4ADE80),
          warning: Color(0xFFFBBF24),
          danger: Color(0xFFF87171),
          isLight: false,
        ),
      IslandThemePreset.roseQuartz => const IslandPalette(
          name: 'Роза',
          background: Color(0xFF1E0F18),
          surface: Color(0x22EC4899),
          border: Color(0x36F472B6),
          accent: Color(0xFFEC4899),
          textPrimary: Color(0xFFFDF2F8),
          textSecondary: Color(0xFFFBCFE8),
          textMuted: Color(0xFF9D6B84),
          success: Color(0xFF34D399),
          warning: Color(0xFFFBBF24),
          danger: Color(0xFFFB7185),
          isLight: false,
        ),
    };
  }

  /// Собирает готовую палитру с учётом пользовательской конфигурации.
  static IslandPalette resolve(IslandThemeConfig config) {
    return byPreset(config.preset).applyConfig(config);
  }
}
