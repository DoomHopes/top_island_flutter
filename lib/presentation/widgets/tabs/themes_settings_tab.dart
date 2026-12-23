import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/island_settings.dart';
import '../../../domain/entities/island_theme_config.dart';
import '../../../domain/entities/sound_effect_kind.dart';
import '../../theme/island_theme_presets.dart';

/// Вкладка выбора тем оформления, цветов, звуков, формы и системных параметров острова.
class ThemesSettingsTab extends StatelessWidget {
  const ThemesSettingsTab({
    super.key,
    required this.palette,
    required this.settings,
    required this.onSelectPreset,
    required this.onSelectAccent,
    required this.onOpacityChanged,
    required this.onShapeChanged,
    required this.onClockFormatChanged,
    required this.onAutoHideChanged,
    required this.onMessengerAlertsChanged,
    required this.onRunOnStartupChanged,
    required this.onSuppressActionCenterChanged,
    required this.onOnlyMessengerNotificationsChanged,
    required this.onSoundsEnabledChanged,
    required this.onPickSound,
    required this.onResetSound,
    required this.onTestSound,
    required this.onClearMutedSenders,
    required this.onOpenLogs,
  });

  final IslandPalette palette;
  final IslandSettings settings;
  final ValueChanged<IslandThemePreset> onSelectPreset;
  final ValueChanged<int?> onSelectAccent;
  final ValueChanged<double> onOpacityChanged;
  final ValueChanged<IslandShapeMode> onShapeChanged;
  final ValueChanged<bool> onClockFormatChanged;
  final ValueChanged<bool> onAutoHideChanged;
  final ValueChanged<bool> onMessengerAlertsChanged;
  final ValueChanged<bool> onRunOnStartupChanged;
  final ValueChanged<bool> onSuppressActionCenterChanged;
  final ValueChanged<bool> onOnlyMessengerNotificationsChanged;
  final ValueChanged<bool> onSoundsEnabledChanged;
  final ValueChanged<SoundEffectKind> onPickSound;
  final ValueChanged<SoundEffectKind> onResetSound;
  final ValueChanged<SoundEffectKind> onTestSound;
  final VoidCallback onClearMutedSenders;
  final VoidCallback onOpenLogs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListView(
        children: <Widget>[
          _SectionLabel(palette: palette, text: 'Тема оформления'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: IslandThemePreset.values.map((preset) {
              final preview = IslandThemePresets.byPreset(preset);
              final selected = settings.themeConfig.preset == preset;
              return _ThemePresetChip(
                palette: palette,
                preview: preview,
                selected: selected,
                onTap: () => onSelectPreset(preset),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 10),
          _SectionLabel(palette: palette, text: 'Цвет акцента'),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              for (final color in IslandThemePresets.accentSwatches)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _AccentDot(
                    color: color,
                    selected:
                        settings.themeConfig.customAccentArgb == color.toARGB32(),
                    borderColor: palette.textPrimary,
                    onTap: () => onSelectAccent(color.toARGB32()),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              _SectionLabel(
                palette: palette,
                text:
                    'Непрозрачность (${(settings.themeConfig.opacity * 100).round()}%)',
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 3,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6),
                    activeTrackColor: palette.accent,
                    inactiveTrackColor: palette.border,
                    thumbColor: palette.accent,
                  ),
                  child: Slider(
                    value: settings.themeConfig.opacity,
                    min: 0.45,
                    max: 1.0,
                    onChanged: onOpacityChanged,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              _SectionLabel(palette: palette, text: 'Стиль'),
              const Spacer(),
              _ShapeButton(
                palette: palette,
                label: 'Остров',
                selected:
                    settings.themeConfig.shapeMode == IslandShapeMode.island,
                onTap: () => onShapeChanged(IslandShapeMode.island),
              ),
              const SizedBox(width: 6),
              _ShapeButton(
                palette: palette,
                label: 'Чёлка',
                selected:
                    settings.themeConfig.shapeMode == IslandShapeMode.notch,
                onTap: () => onShapeChanged(IslandShapeMode.notch),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SettingsToggleRow(
            palette: palette,
            label: 'Запускать при старте Windows',
            value: settings.runOnStartup,
            onChanged: onRunOnStartupChanged,
          ),
          _SettingsToggleRow(
            palette: palette,
            label: 'Скрывать в играх и полноэкранном режиме',
            value: settings.autoHideInFullscreen,
            onChanged: onAutoHideChanged,
          ),
          _SettingsToggleRow(
            palette: palette,
            label: 'Оповещения в острове',
            value: settings.messengerAlertsEnabled,
            onChanged: onMessengerAlertsChanged,
          ),
          _SettingsToggleRow(
            palette: palette,
            label: 'Убирать уведомления из бокового меню Windows',
            value: settings.suppressWindowsActionCenter,
            onChanged: onSuppressActionCenterChanged,
          ),
          _SettingsToggleRow(
            palette: palette,
            label: 'Только Telegram и Discord',
            value: settings.onlyMessengerNotifications,
            onChanged: onOnlyMessengerNotificationsChanged,
          ),
          _SettingsToggleRow(
            palette: palette,
            label: 'Звуки уведомлений и звонков',
            value: settings.soundsEnabled,
            onChanged: onSoundsEnabledChanged,
          ),
          if (settings.soundsEnabled) ...<Widget>[
            const SizedBox(height: 6),
            _SectionLabel(palette: palette, text: 'Звуки (.wav)'),
            const SizedBox(height: 4),
            _SoundPickerRow(
              palette: palette,
              label: 'Telegram',
              customPath: settings.telegramSoundPath,
              onTest: () => onTestSound(SoundEffectKind.telegramMessage),
              onPick: () => onPickSound(SoundEffectKind.telegramMessage),
              onReset: () => onResetSound(SoundEffectKind.telegramMessage),
            ),
            _SoundPickerRow(
              palette: palette,
              label: 'Discord',
              customPath: settings.discordSoundPath,
              onTest: () => onTestSound(SoundEffectKind.discordMessage),
              onPick: () => onPickSound(SoundEffectKind.discordMessage),
              onReset: () => onResetSound(SoundEffectKind.discordMessage),
            ),
            _SoundPickerRow(
              palette: palette,
              label: 'Звонок',
              customPath: settings.callSoundPath,
              onTest: () => onTestSound(SoundEffectKind.incomingCall),
              onPick: () => onPickSound(SoundEffectKind.incomingCall),
              onReset: () => onResetSound(SoundEffectKind.incomingCall),
            ),
          ],
          if (settings.mutedSenders.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Заглушено чатов в острове: ${settings.mutedSenders.length}',
                    style: TextStyle(color: palette.textSecondary, fontSize: 11),
                  ),
                ),
                TextButton(
                  onPressed: onClearMutedSenders,
                  style: TextButton.styleFrom(
                    foregroundColor: palette.accent,
                    minimumSize: const Size(0, 24),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('Сбросить', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ],
          _SettingsToggleRow(
            palette: palette,
            label: '24-часовой формат часов',
            value: settings.use24HourClock,
            onChanged: onClockFormatChanged,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: onOpenLogs,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.textPrimary,
                side: BorderSide(color: palette.border),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 30),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: Icon(
                Icons.terminal_rounded,
                size: 15,
                color: palette.accent,
              ),
              label: const Text(
                'Открыть логи (Talker)',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.palette,
    required this.text,
  });

  final IslandPalette palette;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: palette.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _ThemePresetChip extends StatelessWidget {
  const _ThemePresetChip({
    required this.palette,
    required this.preview,
    required this.selected,
    required this.onTap,
  });

  final IslandPalette palette;
  final IslandPalette preview;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: preview.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? palette.accent : preview.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: preview.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              preview.name,
              style: TextStyle(
                color: preview.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.color,
    required this.selected,
    required this.borderColor,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: selected ? Border.all(color: borderColor, width: 2) : null,
        ),
      ),
    );
  }
}

class _ShapeButton extends StatelessWidget {
  const _ShapeButton({
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IslandPalette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? palette.accent
              : palette.background.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : palette.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.palette,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IslandPalette palette;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 12,
              ),
            ),
          ),
          Transform.scale(
            scale: 0.78,
            child: Switch(
              value: value,
              activeThumbColor: Colors.white,
              activeTrackColor: palette.accent,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _SoundPickerRow extends StatelessWidget {
  const _SoundPickerRow({
    required this.palette,
    required this.label,
    required this.customPath,
    required this.onTest,
    required this.onPick,
    required this.onReset,
  });

  final IslandPalette palette;
  final String label;
  final String? customPath;
  final VoidCallback onTest;
  final VoidCallback onPick;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final fileName = _extractFileName(customPath);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 66,
            child: Text(
              label,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              fileName ?? 'Встроенный',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.textMuted, fontSize: 11),
            ),
          ),
          IconButton(
            onPressed: onTest,
            tooltip: 'Прослушать',
            icon: Icon(Icons.play_arrow_rounded, size: 15, color: palette.accent),
            constraints: const BoxConstraints.tightFor(width: 24, height: 24),
            padding: EdgeInsets.zero,
            splashRadius: 12,
          ),
          IconButton(
            onPressed: onPick,
            tooltip: 'Выбрать свой .wav',
            icon: Icon(
              Icons.folder_open_rounded,
              size: 14,
              color: palette.textSecondary,
            ),
            constraints: const BoxConstraints.tightFor(width: 24, height: 24),
            padding: EdgeInsets.zero,
            splashRadius: 12,
          ),
          if (customPath != null)
            IconButton(
              onPressed: onReset,
              tooltip: 'Вернуть встроенный звук',
              icon: Icon(
                Icons.refresh_rounded,
                size: 14,
                color: palette.textMuted,
              ),
              constraints: const BoxConstraints.tightFor(width: 24, height: 24),
              padding: EdgeInsets.zero,
              splashRadius: 12,
            ),
        ],
      ),
    );
  }

  static String? _extractFileName(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final parts = path.split(RegExp(r'[/\\]'));
    return parts.isEmpty ? path : parts.last;
  }
}
