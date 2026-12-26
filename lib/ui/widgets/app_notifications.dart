import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/notifications/alert_service.dart';
import '../../domain/models/mileage_stats.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import 'component_dialogs.dart';
import 'liquid_glass.dart';

enum AppNotificationKind { info, success, warning, error }

@immutable
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.message,
    required this.timestamp,
    this.title,
    this.kind = AppNotificationKind.info,
    this.read = false,
  });

  final int id;
  final String message;
  final String? title;
  final AppNotificationKind kind;
  final DateTime timestamp;
  final bool read;

  AppNotificationItem copyWith({bool? read}) => AppNotificationItem(
        id: id,
        message: message,
        title: title,
        kind: kind,
        timestamp: timestamp,
        read: read ?? this.read,
      );
}

@immutable
class AppNotificationsState {
  const AppNotificationsState({
    this.history = const [],
    this.activeToast,
  });

  final List<AppNotificationItem> history;
  final AppNotificationItem? activeToast;

  int get unreadCount => history.where((n) => !n.read).length;
}

class AppNotificationsNotifier extends Notifier<AppNotificationsState> {
  static const int _maxHistory = 25;
  int _nextId = 1;
  Timer? _dismissTimer;
  Duration _remainingDuration = const Duration(seconds: 4);

  @override
  AppNotificationsState build() {
    ref.onDispose(() {
      _dismissTimer?.cancel();
      _dismissTimer = null;
    });
    return const AppNotificationsState();
  }

  void show(
    String message, {
    String? title,
    AppNotificationKind kind = AppNotificationKind.info,
    Duration duration = const Duration(seconds: 4),
    bool playSound = true,
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;

    final item = AppNotificationItem(
      id: _nextId++,
      message: trimmed,
      title: title,
      kind: kind,
      timestamp: DateTime.now(),
    );

    final nextHistory = [item, ...state.history].take(_maxHistory).toList();
    state = AppNotificationsState(
      history: nextHistory,
      activeToast: item,
    );

    if (playSound) {
      final bell = ref.read(resolvedBellSoundProvider);
      if (!bell.isSilent && bell.style != null) {
        unawaited(
          NativeNotificationTransport.playBellSound(bell.style!.storageKey),
        );
      }
    }

    _remainingDuration = duration;
    _scheduleDismiss(item.id, duration);
  }

  void _scheduleDismiss(int toastId, Duration duration) {
    _dismissTimer?.cancel();
    _dismissTimer = Timer(duration, () {
      if (!ref.mounted) return;
      if (state.activeToast?.id == toastId) {
        state = AppNotificationsState(
          history: state.history,
          activeToast: null,
        );
      }
    });
  }

  void pauseAutoDismiss() {
    _dismissTimer?.cancel();
  }

  void resumeAutoDismiss() {
    final active = state.activeToast;
    if (active == null) return;
    _scheduleDismiss(
      active.id,
      _remainingDuration < const Duration(seconds: 2)
          ? const Duration(seconds: 2)
          : _remainingDuration,
    );
  }

  void dismissToast() {
    _dismissTimer?.cancel();
    if (state.activeToast == null) return;
    state = AppNotificationsState(
      history: state.history,
      activeToast: null,
    );
  }

  void markAllRead() {
    if (state.unreadCount == 0) return;
    state = AppNotificationsState(
      history: state.history.map((n) => n.copyWith(read: true)).toList(),
      activeToast: state.activeToast,
    );
  }

  void clearHistory() {
    _dismissTimer?.cancel();
    state = const AppNotificationsState();
  }
}

final appNotificationsProvider =
    NotifierProvider<AppNotificationsNotifier, AppNotificationsState>(
  AppNotificationsNotifier.new,
);

/// Displays a compact lower-right Liquid Glass boxed notification toast and
/// records it in the sidebar notification bell feed.
void showAppToast(
  BuildContext context,
  String message, {
  String? title,
  AppNotificationKind? kind,
  Duration duration = const Duration(seconds: 4),
  bool playSound = true,
}) {
  final effectiveKind = kind ?? _inferKind(message);
  ProviderScope.containerOf(context, listen: false)
      .read(appNotificationsProvider.notifier)
      .show(
        message,
        title: title,
        kind: effectiveKind,
        duration: duration,
        playSound: playSound,
      );
}

AppNotificationKind _inferKind(String message) {
  final lower = message.toLowerCase();
  if (lower.contains('failed') ||
      lower.contains('error') ||
      lower.contains('could not') ||
      lower.contains('invalid')) {
    return AppNotificationKind.error;
  }
  if (lower.contains('synced') ||
      lower.contains('saved') ||
      lower.contains('exported') ||
      lower.contains('restored') ||
      lower.contains('added') ||
      lower.contains('connected') ||
      lower.contains('set ') ||
      lower.contains('sent')) {
    return AppNotificationKind.success;
  }
  if (lower.contains('removed') ||
      lower.contains('deleted') ||
      lower.contains('disconnected') ||
      lower.contains('warning')) {
    return AppNotificationKind.warning;
  }
  return AppNotificationKind.info;
}

Color _kindColor(AppNotificationKind kind, AppleColors apple) {
  switch (kind) {
    case AppNotificationKind.success:
      return AppTheme.healthyColor;
    case AppNotificationKind.warning:
      return AppTheme.dueSoonColor;
    case AppNotificationKind.error:
      return AppTheme.overdueColor;
    case AppNotificationKind.info:
      return apple.accent;
  }
}

IconData _kindIcon(AppNotificationKind kind) {
  switch (kind) {
    case AppNotificationKind.success:
      return Icons.check_circle_rounded;
    case AppNotificationKind.warning:
      return Icons.info_rounded;
    case AppNotificationKind.error:
      return Icons.error_rounded;
    case AppNotificationKind.info:
      return Icons.notifications_rounded;
  }
}

/// Compact boxed Liquid Glass notification popup anchored to the lower-right
/// corner of the app window.
class AppToastOverlay extends ConsumerWidget {
  const AppToastOverlay({super.key, this.bottomInset = 16});

  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeToast = ref.watch(
      appNotificationsProvider.select((s) => s.activeToast),
    );
    final isCompact = AdaptiveLayout.isCompact(context);

    return Positioned(
      right: isCompact ? 14 : 18,
      bottom: bottomInset,
      child: SafeArea(
        top: false,
        left: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.18),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: activeToast == null
              ? const SizedBox.shrink(key: ValueKey('empty_toast'))
              : _ToastBox(
                  key: ValueKey('toast_${activeToast.id}'),
                  item: activeToast,
                  onHoverChange: (hovering) {
                    final notifier =
                        ref.read(appNotificationsProvider.notifier);
                    if (hovering) {
                      notifier.pauseAutoDismiss();
                    } else {
                      notifier.resumeAutoDismiss();
                    }
                  },
                  onDismiss: () =>
                      ref.read(appNotificationsProvider.notifier).dismissToast(),
                ),
        ),
      ),
    );
  }
}

class _ToastBox extends StatelessWidget {
  const _ToastBox({
    super.key,
    required this.item,
    required this.onHoverChange,
    required this.onDismiss,
  });

  final AppNotificationItem item;
  final ValueChanged<bool> onHoverChange;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _kindColor(item.kind, apple);

    return MouseRegion(
      onEnter: (_) => onHoverChange(true),
      onExit: (_) => onHoverChange(false),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 230, maxWidth: 320),
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(12),
          blurSigma: 26,
          tintColor:
              isDark ? const Color(0xFF28282C) : const Color(0xFFFAFAFC),
          tintOpacity: isDark ? 0.82 : 0.88,
          rimOpacity: isDark ? 0.24 : 0.72,
          elevated: true,
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(_kindIcon(item.kind), size: 16, color: accent),
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.title != null && item.title!.isNotEmpty) ...[
                      Text(
                        item.title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: apple.label,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      item.message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.32,
                        color: apple.label,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: onDismiss,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: apple.secondaryLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bell icon button placed in the sidebar that opens a frosted Liquid Glass
/// Notification Center popover showing active maintenance alerts and recent
/// in-app notifications.
class SidebarNotificationBell extends ConsumerStatefulWidget {
  const SidebarNotificationBell({super.key});

  @override
  ConsumerState<SidebarNotificationBell> createState() =>
      _SidebarNotificationBellState();
}

class _SidebarNotificationBellState
    extends ConsumerState<SidebarNotificationBell> {
  final GlobalKey _bellKey = GlobalKey();
  bool _hovered = false;
  bool _open = false;

  Future<void> _openPopover() async {
    final triggerBox =
        _bellKey.currentContext?.findRenderObject() as RenderBox?;
    final navigator = Navigator.of(context);
    final overlayBox =
        navigator.overlay?.context.findRenderObject() as RenderBox?;
    if (triggerBox == null || overlayBox == null) return;

    final topLeft = triggerBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final anchorRect = topLeft & triggerBox.size;

    AppHaptics.selection();
    ref.read(appNotificationsProvider.notifier).markAllRead();
    ref.read(appNotificationsProvider.notifier).dismissToast();
    setState(() => _open = true);

    await navigator.push<void>(
      _NotificationCenterRoute(
        anchorRect: anchorRect,
        overlaySize: overlayBox.size,
      ),
    );

    if (mounted) {
      setState(() => _open = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final notifState = ref.watch(appNotificationsProvider);
    final fleet = ref.watch(fleetOverviewProvider).value;
    final alertCount = fleet?.totalAlertsCount ?? 0;
    final overdueCount = fleet?.overdueCount ?? 0;
    final unreadCount = notifState.unreadCount;
    final totalBadge = alertCount + unreadCount;

    final badgeColor = overdueCount > 0
        ? AppTheme.overdueColor
        : alertCount > 0
            ? AppTheme.dueSoonColor
            : apple.accent;

    return Tooltip(
      message: totalBadge > 0
          ? 'Notifications ($totalBadge)'
          : 'Notifications',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openPopover,
          child: AnimatedContainer(
            key: _bellKey,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: _open
                  ? apple.pressedFill
                  : _hovered
                      ? apple.hoverFill
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  totalBadge > 0
                      ? Icons.notifications_rounded
                      : Icons.notifications_none_rounded,
                  size: 17,
                  color: _open || _hovered
                      ? apple.label
                      : totalBadge > 0
                          ? apple.label.withValues(alpha: 0.85)
                          : apple.secondaryLabel,
                ),
                if (totalBadge > 0)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: IgnorePointer(
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 14,
                          minHeight: 14,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Center(
                          child: Text(
                            totalBadge > 9 ? '9+' : '$totalBadge',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCenterRoute extends PopupRoute<void> {
  _NotificationCenterRoute({
    required this.anchorRect,
    required this.overlaySize,
  });

  final Rect anchorRect;
  final Size overlaySize;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss notifications';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    const edgeMargin = 12.0;
    const popoverW = 336.0;
    const maxH = 440.0;

    final width = math.min(popoverW, overlaySize.width - edgeMargin * 2);
    final left = anchorRect.left.clamp(
      edgeMargin,
      math.max(edgeMargin, overlaySize.width - width - edgeMargin),
    ).toDouble();

    final spaceBelow = overlaySize.height - anchorRect.bottom - 8 - edgeMargin;
    final openUpward = spaceBelow < 220 && anchorRect.top > spaceBelow;
    final availableH = math.min(
      maxH,
      math.max(180.0, openUpward ? anchorRect.top - 8 - edgeMargin : spaceBelow),
    );

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return Stack(
      children: [
        Positioned(
          left: left,
          top: openUpward ? null : anchorRect.bottom + 6,
          bottom: openUpward
              ? overlaySize.height - anchorRect.top + 6
              : null,
          width: width,
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              alignment: openUpward ? Alignment.bottomLeft : Alignment.topLeft,
              child: _NotificationCenterPopover(
                maxHeight: availableH,
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificationCenterPopover extends ConsumerStatefulWidget {
  const _NotificationCenterPopover({
    required this.maxHeight,
    required this.onClose,
  });

  final double maxHeight;
  final VoidCallback onClose;

  @override
  ConsumerState<_NotificationCenterPopover> createState() =>
      _NotificationCenterPopoverState();
}

class _NotificationCenterPopoverState
    extends ConsumerState<_NotificationCenterPopover> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 45) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final apple = AppleColors.of(context);
    final notifState = ref.watch(appNotificationsProvider);
    final fleet = ref.watch(fleetOverviewProvider).value;
    final alerts = fleet?.alerts ?? const <MaintenanceAlertItem>[];
    final history = notifState.history;

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onClose();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(13),
        blurSigma: 28,
        tintColor: isDark ? const Color(0xFF28282B) : const Color(0xFFFAFAFC),
        tintOpacity: isDark ? 0.80 : 0.86,
        rimOpacity: isDark ? 0.24 : 0.72,
        elevated: true,
        padding: EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 10, 9),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_rounded,
                      size: 16,
                      color: apple.accent,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Notifications',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: apple.label,
                        ),
                      ),
                    ),
                    if (history.isNotEmpty)
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 24),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          textStyle: const TextStyle(fontSize: 11.5),
                        ),
                        onPressed: () => ref
                            .read(appNotificationsProvider.notifier)
                            .clearHistory(),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: apple.separator),
              if (alerts.isEmpty && history.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 28,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 28,
                        color: apple.tertiaryLabel,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'All caught up',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: apple.label,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Maintenance alerts and sync activity will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: apple.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (alerts.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                            child: Text(
                              'MAINTENANCE ALERTS (${alerts.length})',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: apple.secondaryLabel,
                              ),
                            ),
                          ),
                          for (final alert in alerts.take(6))
                            _AlertNotificationRow(
                              alert: alert,
                              onInspect: () {
                                widget.onClose();
                                showComponentDetailDialog(
                                  context,
                                  ref,
                                  componentId: alert.componentStats.component.id,
                                  bikeName: alert.bike.name,
                                );
                              },
                            ),
                          if (history.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Divider(height: 1, color: apple.separator),
                            ),
                        ],
                        if (history.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                            child: Text(
                              'RECENT ACTIVITY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: apple.secondaryLabel,
                              ),
                            ),
                          ),
                          for (final item in history)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 1),
                                    child: Icon(
                                      _kindIcon(item.kind),
                                      size: 14,
                                      color: _kindColor(item.kind, apple),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.message,
                                          style: TextStyle(
                                            fontSize: 12,
                                            height: 1.3,
                                            color: apple.label,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _relativeTime(item.timestamp),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: apple.tertiaryLabel,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertNotificationRow extends StatefulWidget {
  const _AlertNotificationRow({
    required this.alert,
    required this.onInspect,
  });

  final MaintenanceAlertItem alert;
  final VoidCallback onInspect;

  @override
  State<_AlertNotificationRow> createState() => _AlertNotificationRowState();
}

class _AlertNotificationRowState extends State<_AlertNotificationRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = AppleColors.of(context);
    final stats = widget.alert.componentStats;
    final isOverdue = stats.status == MaintenanceStatus.overdue;
    final color = isOverdue ? AppTheme.overdueColor : AppTheme.dueSoonColor;
    final pct = ((stats.wearFraction ?? 0) * 100).round();

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onInspect,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            color: _hovered ? apple.hoverFill : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stats.component.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: apple.label,
                      ),
                    ),
                    Text(
                      '${widget.alert.bike.name} • $pct% wear',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: apple.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  isOverdue ? 'Overdue' : 'Due Soon',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
