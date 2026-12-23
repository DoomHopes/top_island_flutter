import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/quick_note.dart';
import '../../theme/island_theme_presets.dart';

/// Вкладка быстрых заметок без открытия отдельного приложения.
class NotesTab extends StatefulWidget {
  const NotesTab({
    super.key,
    required this.palette,
    required this.notes,
    required this.onAddNote,
    required this.onToggleNote,
    required this.onRemoveNote,
    required this.onClearCompleted,
  });

  final IslandPalette palette;
  final List<QuickNote> notes;
  final ValueChanged<String> onAddNote;
  final ValueChanged<String> onToggleNote;
  final ValueChanged<String> onRemoveNote;
  final VoidCallback onClearCompleted;

  @override
  State<NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<NotesTab> {
  final TextEditingController _inputController = TextEditingController();

  void _submit() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    widget.onAddNote(text);
    _inputController.clear();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final hasCompleted = widget.notes.any((n) => n.isCompleted);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: <Widget>[
          _NoteInputRow(
            palette: palette,
            controller: _inputController,
            onSubmit: _submit,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: widget.notes.isEmpty
                ? Center(
                    child: Text(
                      'Добавьте быструю заметку или задачу…',
                      style: TextStyle(color: palette.textMuted, fontSize: 12),
                    ),
                  )
                : ListView.separated(
                    itemCount: widget.notes.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 6, color: palette.border),
                    itemBuilder: (context, index) {
                      final note = widget.notes[index];
                      return _QuickNoteRow(
                        palette: palette,
                        note: note,
                        onToggle: () => widget.onToggleNote(note.id),
                        onRemove: () => widget.onRemoveNote(note.id),
                      );
                    },
                  ),
          ),
          if (hasCompleted)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.onClearCompleted,
                style: TextButton.styleFrom(
                  foregroundColor: palette.textSecondary,
                  minimumSize: const Size(0, 24),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text(
                  'Очистить выполненные',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NoteInputRow extends StatelessWidget {
  const _NoteInputRow({
    required this.palette,
    required this.controller,
    required this.onSubmit,
  });

  final IslandPalette palette;
  final TextEditingController controller;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: SizedBox(
            height: 34,
            child: TextField(
              controller: controller,
              maxLength: QuickNote.maxLength,
              onSubmitted: (_) => onSubmit(),
              style: TextStyle(color: palette.textPrimary, fontSize: 12),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Новая быстрая заметка…',
                hintStyle: TextStyle(color: palette.textMuted, fontSize: 12),
                filled: true,
                fillColor: palette.background.withValues(alpha: 0.45),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: palette.accent),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: palette.accent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onSubmit,
            borderRadius: BorderRadius.circular(10),
            child: const SizedBox(
              width: 34,
              height: 34,
              child: Icon(Icons.add_rounded, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickNoteRow extends StatelessWidget {
  const _QuickNoteRow({
    required this.palette,
    required this.note,
    required this.onToggle,
    required this.onRemove,
  });

  final IslandPalette palette;
  final QuickNote note;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        GestureDetector(
          onTap: onToggle,
          child: Icon(
            note.isCompleted
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: note.isCompleted ? palette.success : palette.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: onToggle,
            child: Text(
              note.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: note.isCompleted
                    ? palette.textMuted
                    : palette.textPrimary,
                fontSize: 12,
                decoration: note.isCompleted
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onRemove,
          icon: Icon(Icons.close_rounded, size: 15, color: palette.textMuted),
          constraints: const BoxConstraints.tightFor(width: 26, height: 26),
          padding: EdgeInsets.zero,
          splashRadius: 13,
        ),
      ],
    );
  }
}

