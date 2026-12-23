import '../../core/result/result.dart';
import '../../domain/entities/quick_note.dart';
import '../../domain/repositories/notes_repository.dart';
import '../datasources/local_json_storage_datasource.dart';
import '../models/quick_note_dto.dart';

/// Локальный репозиторий хранения быстрых заметок в `notes.json`.
final class LocalNotesRepository implements NotesRepository {
  const LocalNotesRepository(this._storageDataSource);

  static const String _notesFileName = 'notes.json';
  final JsonStorageDataSource _storageDataSource;

  @override
  Future<Result<List<QuickNote>>> loadNotes() async {
    final raw = await _storageDataSource.readJson(_notesFileName);
    return raw.map(QuickNoteDto.listFromJson);
  }

  @override
  Future<Result<void>> saveNotes(List<QuickNote> notes) {
    return _storageDataSource.writeJson(
      _notesFileName,
      QuickNoteDto.listToJson(notes),
    );
  }
}

