import 'package:flutter/foundation.dart';

import '../../domain/entities/quick_note.dart';
import '../../domain/repositories/notes_repository.dart';

/// Контроллер быстрых заметок острова с локальным сохранением.
final class NotesController extends ChangeNotifier {
  NotesController({
    required this._repository,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final NotesRepository _repository;
  final DateTime Function() _clock;

  List<QuickNote> _notes = const <QuickNote>[];

  /// Неизменяемый список текущих заметок.
  List<QuickNote> get notes => _notes;

  /// Количество невыполненных заметок.
  int get activeCount => _notes.where((n) => !n.isCompleted).length;

  /// Загружает сохранённые заметки при старте приложения.
  Future<void> initialize() async {
    final loaded = await _repository.loadNotes();
    final value = loaded.valueOrNull;
    if (value != null) {
      _notes = List<QuickNote>.unmodifiable(value);
      notifyListeners();
    }
  }

  /// Добавляет новую быструю заметку (игнорирует пустой текст).
  Future<void> addNote(String rawText) async {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return;

    final now = _clock();
    final note = QuickNote.validated(
      id: '${now.microsecondsSinceEpoch}',
      text: trimmed,
      isCompleted: false,
      createdAt: now,
    );
    _notes = List<QuickNote>.unmodifiable(<QuickNote>[note, ..._notes]);
    notifyListeners();
    await _repository.saveNotes(_notes);
  }

  /// Переключает статус выполнения заметки.
  Future<void> toggleCompleted(String id) async {
    _notes = List<QuickNote>.unmodifiable(
      _notes.map(
        (n) => n.id == id ? n.copyWith(isCompleted: !n.isCompleted) : n,
      ),
    );
    notifyListeners();
    await _repository.saveNotes(_notes);
  }

  /// Удаляет заметку по идентификатору.
  Future<void> removeNote(String id) async {
    _notes = List<QuickNote>.unmodifiable(
      _notes.where((n) => n.id != id),
    );
    notifyListeners();
    await _repository.saveNotes(_notes);
  }

  /// Удаляет все выполненные заметки.
  Future<void> clearCompleted() async {
    _notes = List<QuickNote>.unmodifiable(
      _notes.where((n) => !n.isCompleted),
    );
    notifyListeners();
    await _repository.saveNotes(_notes);
  }
}

