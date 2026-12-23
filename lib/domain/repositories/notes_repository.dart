import '../../core/result/result.dart';
import '../entities/quick_note.dart';

/// Контракт локального хранения быстрых заметок.
abstract interface class NotesRepository {
  /// Загружает список сохранённых заметок.
  Future<Result<List<QuickNote>>> loadNotes();

  /// Сохраняет обновлённый список заметок на диск.
  Future<Result<void>> saveNotes(List<QuickNote> notes);
}

