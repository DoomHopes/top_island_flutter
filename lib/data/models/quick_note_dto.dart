import '../../domain/entities/quick_note.dart';

/// DTO сериализации и десериализации списка быстрых заметок в JSON.
abstract final class QuickNoteDto {
  /// Парсит список заметок из JSON-карты `{"notes": [...]}`.
  static List<QuickNote> listFromJson(Map<String, Object?>? json) {
    if (json == null) return const <QuickNote>[];
    final rawList = json['notes'];
    if (rawList is! List) return const <QuickNote>[];

    final notes = <QuickNote>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final id = (item['id'] as String?)?.trim() ?? '';
      final text = (item['text'] as String?)?.trim() ?? '';
      if (id.isEmpty || text.isEmpty) continue;
      final isCompleted = item['isCompleted'] is bool
          ? item['isCompleted']! as bool
          : false;
      final createdAtRaw = item['createdAt'] as String?;
      final createdAt = DateTime.tryParse(createdAtRaw ?? '') ?? DateTime.now();

      notes.add(
        QuickNote.validated(
          id: id,
          text: text,
          isCompleted: isCompleted,
          createdAt: createdAt,
        ),
      );
    }
    return List<QuickNote>.unmodifiable(notes);
  }

  /// Преобразует список заметок в JSON-карту.
  static Map<String, Object?> listToJson(List<QuickNote> notes) {
    return <String, Object?>{
      'notes': notes
          .map(
            (n) => <String, Object?>{
              'id': n.id,
              'text': n.text,
              'isCompleted': n.isCompleted,
              'createdAt': n.createdAt.toIso8601String(),
            },
          )
          .toList(growable: false),
    };
  }
}

