import 'package:material_ui/material_ui.dart';

import '../../core/di/app_composition_root.dart';
import '../../domain/entities/island_theme_config.dart';
import '../controllers/island_shell_controller.dart';
import 'alert_banner_view.dart';
import 'collapsed_pill_view.dart';
import 'expanded_island_view.dart';
import 'logs_page.dart';

/// Корневая оболочка динамического острова с пружинной анимацией открытия/закрытия.
class IslandShellPage extends StatefulWidget {
  const IslandShellPage({
    super.key,
    required this.root,
  });

  final AppCompositionRoot root;

  @override
  State<IslandShellPage> createState() => _IslandShellPageState();
}

class _IslandShellPageState extends State<IslandShellPage> {
  double _lastSyncedWidth = 0;
  double _lastSyncedHeight = 0;

  void _syncRectImmediate({
    required double left,
    required double top,
    required double width,
    required double height,
    required double cornerRadius,
  }) {
    _lastSyncedWidth = width;
    _lastSyncedHeight = height;
    widget.root.shellController.syncInteractiveRect(
      left: left,
      top: top,
      width: width,
      height: height,
      cornerRadius: cornerRadius,
    );
  }

  @override
  Widget build(BuildContext context) {
    final root = widget.root;
    final listenable = Listenable.merge(<Listenable>[
      root.settingsController,
      root.shellController,
      root.mediaController,
      root.timerController,
      root.stopwatchController,
      root.calendarController,
      root.notesController,
      root.notificationsController,
      root.systemMetricsController,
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
              final track = root.mediaController.track;
              final isPlayingTrack = track.hasTrack && track.isPlaying;
              final banner = shell.activeBanner;

              const double expandedWidth = 510;
              const double expandedHeight = 368;
              final bool isIncomingCall = banner is IncomingCallBanner;
              final double bannerWidth = isIncomingCall ? 376 : 288;
              final double bannerHeight = isIncomingCall ? 70 : 46;
              final double collapsedWidth = isPlayingTrack
                  ? 316
                  : (hasActiveCounter
                      ? 196
                      : (settings.use24HourClock ? 104 : 128));
              const double collapsedHeight = 38;

              final double targetWidth;
              final double targetHeight;
              final double cornerRadius;

              if (shell.isExpanded) {
                targetWidth = expandedWidth;
                targetHeight = expandedHeight;
                cornerRadius = 26;
              } else if (banner != null) {
                targetWidth = bannerWidth;
                targetHeight = bannerHeight;
                cornerRadius = isIncomingCall ? 28 : 22;
              } else {
                targetWidth = collapsedWidth;
                targetHeight = collapsedHeight;
                cornerRadius = 20;
              }

              final double topOffset = isNotch ? 0 : 8;
              final double leftOffset =
                  ((constraints.maxWidth - targetWidth) / 2).clamp(0.0, 9999.0);

              // При расширении увеличиваем Win32-регион сразу, чтобы не обрезать анимацию;
              // при сжатии сужаем регион в onEnd, чтобы анимация сворачивания прошла целиком.
              final isGrowing = targetWidth > _lastSyncedWidth ||
                  targetHeight > _lastSyncedHeight ||
                  _lastSyncedWidth == 0;
              if (isGrowing) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _syncRectImmediate(
                    left: leftOffset,
                    top: topOffset,
                    width: targetWidth,
                    height: targetHeight,
                    cornerRadius: cornerRadius,
                  );
                });
              }

              final borderRadius = isNotch
                  ? BorderRadius.only(
                      bottomLeft: Radius.circular(cornerRadius),
                      bottomRight: Radius.circular(cornerRadius),
                    )
                  : BorderRadius.circular(cornerRadius);

              final Color borderColor = (!shell.isExpanded && banner != null)
                  ? AlertBannerView.accentColorFor(banner, palette)
                      .withValues(alpha: 0.72)
                  : palette.border;

              final int pillUnreadCount =
                  root.notificationsController.isSystemListenerActive
                      ? root.notificationsController.totalUnreadCount
                      : root.messengerAlertController.totalUnreadCount;

              // Каждое состояние держит собственный OverflowBox, чтобы уходящий виджет
              // в AnimatedSwitcher не получал сжатые constraints при сворачивании.
              final Widget activeChild;
              if (shell.isLogsOpen) {
                activeChild = _FixedStateViewport(
                  key: const ValueKey<String>('island_logs'),
                  width: expandedWidth - 2,
                  height: expandedHeight - 2,
                  child: LogsPage(
                    talker: root.talkerLogger.talker,
                    palette: palette,
                    onClose: shell.closeLogs,
                  ),
                );
              } else if (shell.isExpanded) {
                activeChild = _FixedStateViewport(
                  key: const ValueKey<String>('island_expanded'),
                  width: expandedWidth - 2,
                  height: expandedHeight - 2,
                  child: ExpandedIslandView(
                    root: root,
                    palette: palette,
                  ),
                );
              } else if (banner != null) {
                activeChild = _FixedStateViewport(
                  key: ValueKey<String>('island_banner_${shell.bannerSequence}'),
                  width: bannerWidth - 2,
                  height: bannerHeight - 2,
                  child: AlertBannerView(
                    palette: palette,
                    banner: banner,
                    displayDuration: shell.bannerDuration,
                    onTap: shell.handleBannerTap,
                    onDismiss: shell.dismissBanner,
                  ),
                );
              } else {
                activeChild = _FixedStateViewport(
                  key: const ValueKey<String>('island_collapsed'),
                  width: collapsedWidth - 2,
                  height: collapsedHeight - 2,
                  child: CollapsedPillView(
                    palette: palette,
                    now: shell.now,
                    use24HourClock: settings.use24HourClock,
                    doNotDisturb: settings.doNotDisturb,
                    track: root.mediaController.track,
                    timerSession: root.timerController.session,
                    stopwatchSession: root.stopwatchController.session,
                    unreadMessengersCount: pillUnreadCount,
                  ),
                );
              }

              final bool showBouncyAlert = !shell.isExpanded && banner != null;

              return Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: topOffset),
                  child: MouseRegion(
                    onEnter: (_) => shell.expand(),
                    onExit: (_) => shell.scheduleCollapse(),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey<int>(
                        showBouncyAlert ? shell.bannerSequence : 0,
                      ),
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      duration: Duration(
                        milliseconds: showBouncyAlert ? 520 : 1,
                      ),
                      builder: (context, progress, child) {
                        // Упругий вертикальный «прыжок» мини-пилюли при новом уведомлении.
                        final double jumpOffset = showBouncyAlert
                            ? _computeBounceOffset(progress)
                            : 0.0;
                        return Transform.translate(
                          offset: Offset(0, jumpOffset),
                          child: child,
                        );
                      },
                      child: AnimatedContainer(
                        duration: Duration(
                          milliseconds: shell.isExpanded ? 290 : 230,
                        ),
                        curve: shell.isExpanded
                            ? const Cubic(0.22, 1.0, 0.36, 1.0)
                            : Curves.easeOutCubic,
                        onEnd: () {
                          if (!mounted) return;
                          _syncRectImmediate(
                            left: leftOffset,
                            top: topOffset,
                            width: targetWidth,
                            height: targetHeight,
                            cornerRadius: cornerRadius,
                          );
                        },
                        width: targetWidth,
                        height: targetHeight,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: palette.background,
                          borderRadius: borderRadius,
                          border: Border.all(
                            color: borderColor,
                            width: showBouncyAlert ? 1.5 : 1,
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final slide = Tween<Offset>(
                              begin: const Offset(0, -0.05),
                              end: Offset.zero,
                            ).animate(animation);
                            final scale = Tween<double>(
                              begin: 0.96,
                              end: 1.0,
                            ).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: slide,
                                child: ScaleTransition(
                                  scale: scale,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: activeChild,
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

  /// Вычисляет затухающую синусоиду «прыжка» пилюли (0 → +4px → -1.5px → +1px → 0).
  double _computeBounceOffset(double t) {
    if (t <= 0 || t >= 1) return 0;
    if (t < 0.30) {
      return 4.0 * Curves.easeOut.transform(t / 0.30);
    }
    if (t < 0.60) {
      final p = (t - 0.30) / 0.30;
      return 4.0 - 5.5 * Curves.easeInOut.transform(p);
    }
    if (t < 0.82) {
      final p = (t - 0.60) / 0.22;
      return -1.5 + 2.5 * Curves.easeOut.transform(p);
    }
    final p = (t - 0.82) / 0.18;
    return 1.0 * (1.0 - Curves.easeInOut.transform(p));
  }
}

/// Фиксирует целевые размеры состояния острова, исключая overflow на промежуточных кадрах.
class _FixedStateViewport extends StatelessWidget {
  const _FixedStateViewport({
    super.key,
    required this.width,
    required this.height,
    required this.child,
  });

  final double width;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return OverflowBox(
      alignment: Alignment.topCenter,
      minWidth: width,
      maxWidth: width,
      minHeight: height,
      maxHeight: height,
      child: SizedBox(
        width: width,
        height: height,
        child: child,
      ),
    );
  }
}
