import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../domain/entities/messenger_alert.dart';
import '../controllers/island_shell_controller.dart';
import '../theme/island_theme_presets.dart';

/// Всплывающий баннер острова:
/// - компактный «прыгающий» мини-баннер (`288×46`) для новых сообщений;
/// - расширенный пульсирующий баннер (`376×70`) для входящих звонков Telegram/Discord.
class AlertBannerView extends StatefulWidget {
  const AlertBannerView({
    super.key,
    required this.palette,
    required this.banner,
    required this.displayDuration,
    required this.onTap,
    required this.onDismiss,
  });

  final IslandPalette palette;
  final IslandBanner banner;
  final Duration displayDuration;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  /// Возвращает акцентный цвет источника уведомления для подсветки рамки острова.
  static Color accentColorFor(IslandBanner banner, IslandPalette palette) {
    return switch (banner) {
      IncomingCallBanner() => const Color(0xFF22C55E),
      MessengerIslandBanner(:final alert) => alert.kind == MessengerKind.telegram
          ? const Color(0xFF2AABEE)
          : const Color(0xFF5865F2),
      SystemNotificationBanner(:final notification) =>
        switch (notification.messengerKind) {
          MessengerKind.telegram => const Color(0xFF2AABEE),
          MessengerKind.discord => const Color(0xFF5865F2),
          null => palette.accent,
        },
      TimerFinishedBanner() => palette.success,
    };
  }

  @override
  State<AlertBannerView> createState() => _AlertBannerViewState();
}

class _AlertBannerViewState extends State<AlertBannerView>
    with TickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final AnimationController _callPulseController;
  late final AnimationController _countdownController;
  late final Animation<double> _iconJumpY;
  late final Animation<double> _iconScale;

  @override
  void initState() {
    super.initState();

    // Упругий двойной «прыжок» иконки при прилёте нового уведомления.
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..forward();

    _iconJumpY = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0, end: -5.5)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 22,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: -5.5, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.0, end: -2.8)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 22,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: -2.8, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 36,
      ),
    ]).animate(_bounceController);

    _iconScale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.78, end: 1.16)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.16, end: 0.95)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.95, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
    ]).animate(_bounceController);

    // Непрерывная пульсация/подпрыгивание для входящего звонка.
    _callPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
    if (widget.banner is IncomingCallBanner) {
      _callPulseController.repeat(reverse: true);
    }

    _countdownController = AnimationController(
      vsync: this,
      duration: widget.displayDuration,
    )..forward();
  }

  @override
  void didUpdateWidget(covariant AlertBannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banner != widget.banner ||
        oldWidget.displayDuration != widget.displayDuration) {
      _bounceController.forward(from: 0);
      _countdownController
        ..duration = widget.displayDuration
        ..forward(from: 0);
      if (widget.banner is IncomingCallBanner) {
        _callPulseController.repeat(reverse: true);
      } else {
        _callPulseController.stop();
      }
    }
  }

  @override
  void dispose() {
    _bounceController.dispose();
    _callPulseController.dispose();
    _countdownController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = widget.banner;
    if (banner is IncomingCallBanner) {
      return _IncomingCallBannerLayout(
        palette: widget.palette,
        callBanner: banner,
        pulseAnimation: _callPulseController,
        onAcceptOpen: widget.onTap,
        onDismiss: widget.onDismiss,
      );
    }

    final palette = widget.palette;
    final badgeColor = AlertBannerView.accentColorFor(banner, palette);

    final (IconData icon, String title, String subtitle, Uint8List? iconBytes) =
        switch (banner) {
      MessengerIslandBanner(:final alert) => (
          alert.kind == MessengerKind.telegram
              ? Icons.send_rounded
              : Icons.forum_rounded,
          alert.title,
          alert.subtitle,
          null,
        ),
      SystemNotificationBanner(:final notification) => (
          switch (notification.messengerKind) {
            MessengerKind.telegram => Icons.send_rounded,
            MessengerKind.discord => Icons.forum_rounded,
            null => Icons.notifications_active_rounded,
          },
          notification.title,
          notification.body.isNotEmpty
              ? notification.body
              : notification.appName,
          notification.iconBytes,
        ),
      TimerFinishedBanner() => (
          Icons.alarm_on_rounded,
          'Таймер завершён',
          'Нажмите, чтобы открыть',
          null,
        ),
      IncomingCallBanner() => (
          Icons.call_rounded,
          'Звонок',
          '',
          null,
        ),
    };

    // Компактный «прыгающий» мини-баннер (`288×46`) для новых уведомлений.
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: widget.onTap,
        child: Stack(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 5, 8, 7),
              child: Row(
                children: <Widget>[
                  AnimatedBuilder(
                    animation: _bounceController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _iconJumpY.value),
                        child: Transform.scale(
                          scale: _iconScale.value,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.24),
                              borderRadius: BorderRadius.circular(9),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: badgeColor.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: iconBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              iconBytes,
                              width: 26,
                              height: 26,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) =>
                                  Icon(icon, color: badgeColor, size: 14),
                            ),
                          )
                        : Icon(icon, color: badgeColor, size: 14),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 10.5,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onDismiss,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: palette.textMuted,
                    ),
                    splashRadius: 12,
                    constraints:
                        const BoxConstraints.tightFor(width: 22, height: 22),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            // Тонкая полоска обратного отсчёта внизу мини-баннера.
            Positioned(
              left: 16,
              right: 16,
              bottom: 2,
              child: AnimatedBuilder(
                animation: _countdownController,
                builder: (context, _) {
                  final remaining =
                      (1.0 - _countdownController.value).clamp(0.0, 1.0);
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: remaining,
                      minHeight: 2,
                      backgroundColor: palette.border.withValues(alpha: 0.25),
                      valueColor: AlwaysStoppedAnimation<Color>(badgeColor),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IncomingCallBannerLayout extends StatelessWidget {
  const _IncomingCallBannerLayout({
    required this.palette,
    required this.callBanner,
    required this.pulseAnimation,
    required this.onAcceptOpen,
    required this.onDismiss,
  });

  final IslandPalette palette;
  final IncomingCallBanner callBanner;
  final Animation<double> pulseAnimation;
  final VoidCallback onAcceptOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final call = callBanner.call;
    final sourceLabel = switch (call.messengerKind) {
      MessengerKind.telegram => 'Telegram · Входящий звонок',
      MessengerKind.discord => 'Discord · Входящий звонок',
      null => '${call.appName} · Входящий звонок',
    };
    const green = Color(0xFF22C55E);
    const red = Color(0xFFEF4444);

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            AnimatedBuilder(
              animation: pulseAnimation,
              builder: (context, child) {
                final t = pulseAnimation.value;
                return Transform.translate(
                  offset: Offset(0, -3.0 * t),
                  child: Transform.scale(
                    scale: 0.96 + 0.10 * t,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: green.withValues(alpha: 0.18 + 0.28 * t),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                  ),
                );
              },
              child: const Icon(
                Icons.phone_in_talk_rounded,
                color: green,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    call.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sourceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: green,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            _CallActionCircle(
              color: red,
              icon: Icons.call_end_rounded,
              tooltip: 'Скрыть',
              onTap: onDismiss,
            ),
            const SizedBox(width: 8),
            _CallActionCircle(
              color: green,
              icon: Icons.call_rounded,
              tooltip: 'Открыть звонок',
              onTap: onAcceptOpen,
            ),
          ],
        ),
      ),
    );
  }
}

class _CallActionCircle extends StatelessWidget {
  const _CallActionCircle({
    required this.color,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, color: Colors.white, size: 17),
          ),
        ),
      ),
    );
  }
}
