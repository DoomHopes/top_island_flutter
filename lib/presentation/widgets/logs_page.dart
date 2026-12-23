import 'package:material_ui/material_ui.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../theme/island_theme_presets.dart';

/// Компактная страница просмотра логов `TalkerScreen` внутри динамического острова.
class LogsPage extends StatelessWidget {
  const LogsPage({
    super.key,
    required this.talker,
    required this.palette,
    required this.onClose,
  });

  final Talker talker;
  final IslandPalette palette;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final talkerTheme = TalkerScreenTheme(
      backgroundColor: palette.background,
      cardColor: palette.surface,
      textColor: palette.textPrimary,
    );

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          child: Row(
            children: <Widget>[
              Material(
                color: palette.surface,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onClose,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.arrow_back_rounded,
                          size: 15,
                          color: palette.textPrimary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Назад',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.terminal_rounded,
                size: 16,
                color: palette.accent,
              ),
              const SizedBox(width: 6),
              Text(
                'Логи Talker',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: talker.cleanHistory,
                style: TextButton.styleFrom(
                  foregroundColor: palette.textSecondary,
                  minimumSize: const Size(0, 26),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 14),
                label: const Text('Очистить', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
            child: TalkerScreen(
              talker: talker,
              theme: talkerTheme,
              appBarTitle: '',
              appBarLeading: const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}
