import 'package:material_ui/material_ui.dart';

import '../../domain/entities/messenger_alert.dart';
import '../controllers/island_shell_controller.dart';
import '../theme/island_theme_presets.dart';

/// Всплывающий баннер оповещений с пульсирующим бейджем и полоской обратного отсчёта.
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
  late final AnimationController _pulseController;
  late final AnimationController _countdownController;
  late final Animation<double> _pulseScale;
  late final Animation<double> _pulseGlow;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseScale = Tween<double>(begin: 0.94, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );
    _pulseGlow = Tween<double>(begin: 0.16, end: 0.42).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );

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
      _countdownController
        ..duration = widget.displayDuration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _countdownController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final badgeColor = AlertBannerView.accentColorFor(widget.banner, palette);

    final (IconData icon, String title, String subtitle) =
        switch (widget.banner) {
      MessengerIslandBanner(:final alert) => (
          alert.kind == MessengerKind.telegram
              ? Icons.send_rounded
              : Icons.forum_rounded,
          alert.title,
          alert.subtitle,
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
        ),
      TimerFinishedBanner() => (
          Icons.alarm_on_rounded,
          'Таймер завершён',
          'Нажмите, чтобы открыть таймер',
        ),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: widget.onTap,
        child: Stack(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 10),
              child: Row(
                children: <Widget>[
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseScale.value,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: badgeColor.withValues(
                                  alpha: _pulseGlow.value,
                                ),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: Icon(icon, color: badgeColor, size: 18),
                  ),
                  const SizedBox(width: 10),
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
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onDismiss,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: palette.textMuted,
                    ),
                    splashRadius: 14,
                    constraints:
                        const BoxConstraints.tightFor(width: 28, height: 28),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            // Полоска обратного отсчёта времени показа уведомления внизу баннера.
            Positioned(
              left: 18,
              right: 18,
              bottom: 3,
              child: AnimatedBuilder(
                animation: _countdownController,
                builder: (context, _) {
                  final remaining =
                      (1.0 - _countdownController.value).clamp(0.0, 1.0);
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: remaining,
                      minHeight: 2.5,
                      backgroundColor: palette.border.withValues(alpha: 0.35),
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
