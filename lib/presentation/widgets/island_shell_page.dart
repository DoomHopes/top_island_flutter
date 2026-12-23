import 'package:material_ui/material_ui.dart';

import '../../core/di/app_composition_root.dart';
import '../../domain/entities/island_theme_config.dart';
import 'alert_banner_view.dart';
import 'collapsed_pill_view.dart';
import 'expanded_island_view.dart';

/// Корневая оболочка динамического острова: управляет размерами, анимациями и click-through.
class IslandShellPage extends StatelessWidget {
  const IslandShellPage({
    super.key,
    required this.root,
  });

  final AppCompositionRoot root;

  @override
  Widget build(BuildContext context) {
    final listenable = Listenable.merge(<Listenable>[
      root.settingsController,
      root.shellController,
      root.mediaController,
      root.timerController,
      root.stopwatchController,
      root.calendarController,
      root.notesController,
      root.notificationsController,
      root.screenTimeController,
      root.messengerAlertController,
    ]);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: listenable,
            builder: (context, _) {
              final shell = root.shellController;
              final settings = root.settingsController.settings;
              final palette = root.settingsController.palette;
              final isNotch =
                  settings.themeConfig.shapeMode == IslandShapeMode.notch;

              final hasActiveCounter = root.timerController.session.isActive ||
                  root.stopwatchController.session.isRunning ||
                  root.stopwatchController.session.hasElapsed;
              final hasTrack = root.mediaController.track.hasTrack;
              final banner = shell.activeBanner;

              final double targetWidth;
              final double targetHeight;
              final double cornerRadius;

              if (shell.isExpanded) {
                targetWidth = 510;
                targetHeight = 368;
                cornerRadius = 26;
              } else if (banner != null) {
                targetWidth = 340;
                targetHeight = 58;
                cornerRadius = 24;
              } else {
                targetWidth = (hasTrack || hasActiveCounter) ? 316 : 244;
                targetHeight = 38;
                cornerRadius = 20;
              }

              final double topOffset = isNotch ? 0 : 8;
              final double leftOffset =
                  ((constraints.maxWidth - targetWidth) / 2).clamp(0.0, 9999.0);

              WidgetsBinding.instance.addPostFrameCallback((_) {
                shell.syncInteractiveRect(
                  left: leftOffset,
                  top: topOffset,
                  width: targetWidth,
                  height: targetHeight,
                  cornerRadius: cornerRadius,
                );
              });

              final borderRadius = isNotch
                  ? BorderRadius.only(
                      bottomLeft: Radius.circular(cornerRadius),
                      bottomRight: Radius.circular(cornerRadius),
                    )
                  : BorderRadius.circular(cornerRadius);

              final double innerWidth = targetWidth - 2;
              final double innerHeight = targetHeight - 2;

              return Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: topOffset),
                  child: MouseRegion(
                    onEnter: (_) => shell.expand(),
                    onExit: (_) => shell.scheduleCollapse(),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      width: targetWidth,
                      height: targetHeight,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: borderRadius,
                        border: Border.all(
                          color: palette.border,
                          width: 1,
                        ),
                      ),
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: innerWidth,
                        maxWidth: innerWidth,
                        minHeight: innerHeight,
                        maxHeight: innerHeight,
                        child: SizedBox(
                          width: innerWidth,
                          height: innerHeight,
                          child: shell.isExpanded
                              ? ExpandedIslandView(
                                  root: root,
                                  palette: palette,
                                )
                              : banner != null
                                  ? AlertBannerView(
                                      palette: palette,
                                      banner: banner,
                                      onTap: shell.handleBannerTap,
                                      onDismiss: shell.dismissBanner,
                                    )
                                  : CollapsedPillView(
                                      palette: palette,
                                      now: shell.now,
                                      use24HourClock: settings.use24HourClock,
                                      doNotDisturb: settings.doNotDisturb,
                                      track: root.mediaController.track,
                                      timerSession: root.timerController.session,
                                      stopwatchSession:
                                          root.stopwatchController.session,
                                      unreadMessengersCount: root
                                              .messengerAlertController
                                              .totalUnreadCount >
                                          0
                                          ? root.messengerAlertController
                                              .totalUnreadCount
                                          : root.notificationsController.count,
                                    ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
