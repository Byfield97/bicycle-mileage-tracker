import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/distance_unit.dart';
import '../../domain/models/mileage_stats.dart';

class MaintenanceNotificationMessage {
  const MaintenanceNotificationMessage({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.body,
    this.bellStyle,
  });

  final String id;
  final String title;
  final String subtitle;
  final String body;

  /// Optional BikeBar bell style storage key (e.g. `'classic'`, `'tarranT1Pro'`),
  /// `'silent'` to mute sound, or `null` to use the OS default sound.
  final String? bellStyle;
}

/// Abstract transport for sending OS notifications and updating Dock badges
/// (swappable in unit tests without platform channels).
abstract class NotificationTransport {
  Future<bool> requestPermission();
  Future<void> showNotification(MaintenanceNotificationMessage message);
  Future<void> setDockBadge(int count);
}

/// Native Apple `UNUserNotificationCenter` + macOS Dock badge transport via
/// `MethodChannel('com.bicycletracker/notifications')` — zero external pub
/// packages required.
class NativeNotificationTransport implements NotificationTransport {
  const NativeNotificationTransport();

  static const MethodChannel _channel =
      MethodChannel('com.bicycletracker/notifications');

  bool get _isApplePlatform => Platform.isMacOS || Platform.isIOS;

  @override
  Future<bool> requestPermission() async {
    if (!_isApplePlatform) return false;
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestPermission') ?? false;
      return granted;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> showNotification(MaintenanceNotificationMessage message) async {
    if (!_isApplePlatform) return;
    try {
      await _channel.invokeMethod<void>('showNotification', {
        'id': message.id,
        'title': message.title,
        'subtitle': message.subtitle,
        'body': message.body,
        if (message.bellStyle != null) 'bellStyle': message.bellStyle,
      });
    } on MissingPluginException {
      // Ignore in headless tests.
    } on PlatformException {
      // Ignore OS notification errors so syncs never fail.
    }
  }

  /// Synthesizes and plays the exact BikeBar bicycle bell for [styleKey]
  /// (`classic`, `road`, `mtb`, `longTailCargo`, `tarranT1Pro`,
  /// `univegaGranTurismo`) natively via NSSound (macOS) or AVAudioPlayer (iOS).
  static Future<void> playBellSound(String styleKey) async {
    if (!(Platform.isMacOS || Platform.isIOS)) return;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      await _channel.invokeMethod<void>('playBellSound', {'style': styleKey});
    } on MissingPluginException {
      // Ignore in headless tests.
    } on PlatformException {
      // Ignore audio device errors.
    }
  }

  @override
  Future<void> setDockBadge(int count) async {
    if (!_isApplePlatform) return;
    try {
      await _channel.invokeMethod<void>('setDockBadge', {'count': count});
    } on MissingPluginException {
      // Ignore in headless tests.
    } on PlatformException {
      // Ignore errors.
    }
  }
}

/// Evaluates component wear status and fires native OS alerts exactly once
/// whenever a component crosses into `dueSoon` or `overdue`, resetting cleanly
/// when a resetting service event is logged.
class AlertService {
  AlertService({NotificationTransport? transport})
      : _transport = transport ?? const NativeNotificationTransport();

  final NotificationTransport _transport;

  static const String prefAlertsEnabledKey = 'maintenance_alerts_enabled';
  static const String prefDockBadgeEnabledKey = 'maintenance_dock_badge_enabled';
  static const String prefDueSoonThresholdPctKey = 'maintenance_due_soon_pct';
  static const String _prefNotifiedStateKey = 'maintenance_notified_state_json';

  Future<bool> requestPermission() => _transport.requestPermission();

  Future<void> syncDockBadge({
    required int alertCount,
    required bool dockBadgeEnabled,
  }) async {
    await _transport.setDockBadge(dockBadgeEnabled ? alertCount : 0);
  }

  Future<void> playBell(BikeBarStyle style) =>
      NativeNotificationTransport.playBellSound(style.storageKey);

  Future<void> sendTestNotification({String? bellStyle}) async {
    await _transport.requestPermission();
    await _transport.showNotification(
      MaintenanceNotificationMessage(
        id: 'bicycle_mileage_test_alert',
        title: 'Maintenance Alerts Active',
        subtitle: 'VeloTracker',
        body:
            'You will be notified whenever a ride pushes a component past its service threshold.',
        bellStyle: bellStyle,
      ),
    );
  }

  /// Evaluates [fleet] alerts and dispatches notifications only for components
  /// that have newly entered `dueSoon` or `overdue` since their last resetting
  /// service. Returns the list of notifications sent.
  Future<List<MaintenanceNotificationMessage>> evaluateAndNotify({
    required FleetOverviewStats fleet,
    required DistanceUnit unit,
    required bool alertsEnabled,
    required bool dockBadgeEnabled,
    String? bellStyle,
  }) async {
    await syncDockBadge(
      alertCount: fleet.totalAlertsCount,
      dockBadgeEnabled: dockBadgeEnabled,
    );

    if (!alertsEnabled) {
      return const [];
    }

    final prefs = await SharedPreferences.getInstance();
    final stateMap = _loadNotifiedMap(prefs);
    final sent = <MaintenanceNotificationMessage>[];
    final activeAlertIds = <String>{};
    var stateChanged = false;

    for (final alert in fleet.alerts) {
      final stats = alert.componentStats;
      final comp = stats.component;
      if (stats.status != MaintenanceStatus.dueSoon &&
          stats.status != MaintenanceStatus.overdue) {
        continue;
      }

      final key = '${comp.id}';
      activeAlertIds.add(key);

      final resetIso =
          stats.lastResettingServiceAt?.toUtc().toIso8601String() ?? 'none';
      final currentStatusKey = stats.status.name;

      final previous = stateMap[key];
      final prevStatus = previous?['status'] as String?;
      final prevResetIso = previous?['resetIso'] as String?;

      final sameCycle = prevResetIso == resetIso;
      final alreadyNotifiedThisOrHigher = sameCycle &&
          (prevStatus == currentStatusKey ||
              (prevStatus == MaintenanceStatus.overdue.name &&
                  currentStatusKey == MaintenanceStatus.dueSoon.name));

      if (alreadyNotifiedThisOrHigher) {
        continue;
      }

      final pct = ((stats.wearFraction ?? 0.0) * 100).round();
      final interval = stats.serviceIntervalMeters ?? 0.0;
      final isOverdue = stats.status == MaintenanceStatus.overdue;

      final msg = MaintenanceNotificationMessage(
        id: 'comp_${comp.id}_$currentStatusKey',
        title: isOverdue
            ? 'Service Overdue: ${comp.name}'
            : 'Service Due Soon: ${comp.name}',
        subtitle: '${alert.bike.name} • ${comp.category}',
        body:
            '${unit.format(stats.distanceSinceServiceMeters)} of ${unit.format(interval, decimals: 0)} ($pct% wear).',
        bellStyle: sent.isEmpty ? bellStyle : 'silent',
      );

      await _transport.showNotification(msg);
      sent.add(msg);
      stateMap[key] = {
        'status': currentStatusKey,
        'resetIso': resetIso,
      };
      stateChanged = true;
    }

    // Prune entries for components that were serviced (no longer alerting) so
    // they can notify fresh on their next maintenance cycle.
    final staleKeys =
        stateMap.keys.where((k) => !activeAlertIds.contains(k)).toList();
    for (final k in staleKeys) {
      stateMap.remove(k);
      stateChanged = true;
    }

    if (stateChanged) {
      await prefs.setString(_prefNotifiedStateKey, jsonEncode(stateMap));
    }

    return sent;
  }

  Future<void> clearNotifiedHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefNotifiedStateKey);
  }

  Map<String, Map<String, dynamic>> _loadNotifiedMap(SharedPreferences prefs) {
    final raw = prefs.getString(_prefNotifiedStateKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
      );
    } catch (_) {
      return {};
    }
  }
}
