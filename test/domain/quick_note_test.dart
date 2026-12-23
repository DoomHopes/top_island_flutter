import 'package:flutter_test/flutter_test.dart';
import 'package:top_island_flutter/core/result/result.dart';
import 'package:top_island_flutter/data/models/quick_note_dto.dart';
import 'package:top_island_flutter/domain/entities/quick_note.dart';
import 'package:top_island_flutter/domain/repositories/notes_repository.dart';
import 'package:top_island_flutter/presentation/controllers/notes_controller.dart';

final class _InMemoryNotesRepository implements NotesRepository {
  List<QuickNote> saved = const <QuickNote>[];

  @override
  Future<Result<List<QuickNote>>> loadNotes() async {
    return Success<List<QuickNote>>(saved);
  }

  @override
  Future<Result<void>> saveNotes(List<QuickNote> notes) async {
    saved = List<QuickNote>.unmodifiable(notes);
    return const Success<void>(null);
  }
}

void main() {
  group('QuickNote и NotesController', () {
    test('валидирует пустой текст и обрезает пробелы', () {
      expect(
        () => QuickNote.validated(
          id: '1',
          text: '   ',
          isCompleted: false,
          createdAt: DateTime(2026, 12, 23),
        ),
        throwsArgumentError,
      );

      final note = QuickNote.validated(
        id: '1',
        text: '  Купить кофе  ',
        isCompleted: false,
        createdAt: DateTime(2026, 12, 23),
      );
      expect(note.text, 'Купить кофе');
    });

    test('добавляет, отмечает и очищает выполненные заметки', () async {
      final repo = _InMemoryNotesRepository();
      final controller = NotesController(repository: repo);

      await controller.addNote('Позвонить клиенту');
      await controller.addNote('Проверить релиз');
      expect(controller.notes.length, 2);
      expect(controller.activeCount, 2);

      await controller.toggleCompleted(controller.notes.first.id);
      expect(controller.activeCount, 1);

      await controller.clearCompleted();
      expect(controller.notes.length, 1);
      expect(repo.saved.length, 1);
    });

    test('DTO корректно сериализует и восстанавливает заметки', () {
      final original = <QuickNote>[
        QuickNote.validated(
          id: 'n1',
          text: 'Тестовая заметка',
          isCompleted: true,
          createdAt: DateTime(2026, 12, 23, 10, 30),
        ),
      ];
      final restored = QuickNoteDto.listFromJson(
        QuickNoteDto.listToJson(original),
      );
      expect(restored.length, 1);
      expect(restored.first.id, 'n1');
      expect(restored.first.text, 'Тестовая заметка');
      expect(restored.first.isCompleted, isTrue);
    });
  });
}

