import 'package:meta/meta.dart';

/// Неизменяемая сущность быстрой заметки острова.
@immutable
final class QuickNote {
  const QuickNote._({
    required this.id,
    required this.text,
    required this.isCompleted,
    required this.createdAt,
  });

  /// Максимальная длина текста одной быстрой заметки.
  static const int maxLength = 200;

  /// Создаёт валидированную заметку (обрезает пробелы и проверяет непустоту).
  factory QuickNote.validated({
    required String id,
    required String text,
    required bool isCompleted,
    required DateTime createdAt,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Текст заметки не может быть пустым');
    }
    final normalized =
        trimmed.length > maxLength ? trimmed.substring(0, maxLength) : trimmed;
    return QuickNote._(
      id: id,
      text: normalized,
      isCompleted: isCompleted,
      createdAt: createdAt,
    );
  }

  /// Уникальный идентификатор заметки.
  final String id;

  /// Содержимое заметки.
  final String text;

  /// Признак выполненной заметки.
  final bool isCompleted;

  /// Время создания заметки.
  final DateTime createdAt;

  QuickNote copyWith({
    String? text,
    bool? isCompleted,
  }) {
    return QuickNote.validated(
      id: id,
      text: text ?? this.text,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
    );
  }
}

