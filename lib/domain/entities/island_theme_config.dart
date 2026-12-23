import 'package:meta/meta.dart';

/// Встроенные пресеты оформления динамического острова.
enum IslandThemePreset {
  obsidianDark,
  frostedLight,
  midnightPurple,
  deepOcean,
  emeraldForest,
  sunsetAmber,
  roseQuartz,
}

/// Геометрическая форма острова у верхнего края экрана.
enum IslandShapeMode {
  /// Плавающая пилюля с небольшим отступом сверху.
  island,

  /// Пристыкованная к верхнему краю «чёлка».
  notch,
}

/// Неизменяемая конфигурация темы оформления острова (чистый Dart, цвета в ARGB).
@immutable
final class IslandThemeConfig {
  const IslandThemeConfig._({
    required this.preset,
    required this.shapeMode,
    required this.opacity,
    this.customAccentArgb,
  });

  /// Создаёт валидированную конфигурацию темы (прозрачность ограничена `0.45..1.0`).
  factory IslandThemeConfig.validated({
    required IslandThemePreset preset,
    required IslandShapeMode shapeMode,
    required double opacity,
    int? customAccentArgb,
  }) {
    final safeOpacity = opacity.clamp(0.45, 1.0);
    return IslandThemeConfig._(
      preset: preset,
      shapeMode: shapeMode,
      opacity: safeOpacity,
      customAccentArgb: customAccentArgb,
    );
  }

  /// Тема по умолчанию.
  static final IslandThemeConfig defaultConfig = IslandThemeConfig.validated(
    preset: IslandThemePreset.obsidianDark,
    shapeMode: IslandShapeMode.island,
    opacity: 0.94,
  );

  /// Выбранный пресет палитры.
  final IslandThemePreset preset;

  /// Форма острова (`island` или `notch`).
  final IslandShapeMode shapeMode;

  /// Непрозрачность фона острова (`0.45..1.0`).
  final double opacity;

  /// Пользовательский акцентный цвет в формате ARGB (`0xAARRGGBB`), либо `null` для цвета пресета.
  final int? customAccentArgb;

  IslandThemeConfig copyWith({
    IslandThemePreset? preset,
    IslandShapeMode? shapeMode,
    double? opacity,
    int? customAccentArgb,
    bool clearCustomAccent = false,
  }) {
    return IslandThemeConfig.validated(
      preset: preset ?? this.preset,
      shapeMode: shapeMode ?? this.shapeMode,
      opacity: opacity ?? this.opacity,
      customAccentArgb:
          clearCustomAccent ? null : (customAccentArgb ?? this.customAccentArgb),
    );
  }
}

