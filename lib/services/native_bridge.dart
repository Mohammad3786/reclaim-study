import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/models.dart';

/// Bridges Flutter to native Android Kotlin services:
/// atomic JSON storage, UsageEvents monitor, AccessibilityService blocker,
/// WindowManager overlay shield, foreground watchdog, battery exemption,
/// DND toggle, WakeLock, and offline AudioTrack ambient sound mixer.
class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.reclaim.study/native');

  static Future<String?> readState() async {
    try {
      return await _channel.invokeMethod<String>('readState');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> writeState(String json) async {
    try {
      final res = await _channel.invokeMethod<bool>('writeState', {'data': json});
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<PermissionsStatus> getPermissionsStatus() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getPermissionsStatus');
      if (map == null) return const PermissionsStatus();
      return PermissionsStatus(
        usageAccess: (map['usageAccess'] as bool?) ?? false,
        accessibility: (map['accessibility'] as bool?) ?? false,
        accessibilityConnected: (map['accessibilityConnected'] as bool?) ?? false,
        overlay: (map['overlay'] as bool?) ?? false,
        batteryExempt: (map['batteryExempt'] as bool?) ?? false,
        dndPolicy: (map['dndPolicy'] as bool?) ?? false,
        notifications: (map['notifications'] as bool?) ?? false,
        watchdogRunning: (map['watchdogRunning'] as bool?) ?? false,
        heartbeatAgeSec: (map['heartbeatAgeSec'] as int?) ?? -1,
        lastSeenPackage: (map['lastSeenPackage'] as String?) ?? '',
        lastUrlDetected: (map['lastUrlDetected'] as String?) ?? '',
        lastError: (map['lastError'] as String?) ?? '',
        blockedCount: (map['blockedCount'] as int?) ?? 0,
      );
    } catch (_) {
      return const PermissionsStatus();
    }
  }

  static Future<void> openAppInfoSettings() async {
    try {
      await _channel.invokeMethod('openAppInfoSettings');
    } catch (_) {}
  }

  static Future<void> openUsageSettings() async {
    try {
      await _channel.invokeMethod('openUsageSettings');
    } catch (_) {}
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  static Future<void> openDndSettings() async {
    try {
      await _channel.invokeMethod('openDndSettings');
    } catch (_) {}
  }

  static Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  static Future<bool> testShieldOverlay() async {
    try {
      final res = await _channel.invokeMethod<bool>('testShieldOverlay');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<BlockedEventItem>> getBlockedEventsLog() async {
    try {
      final list = await _channel.invokeListMethod<dynamic>('getBlockedEventsLog');
      if (list == null) return [];
      return list.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        final ts = (m['timestamp'] as num?)?.toInt() ?? 0;
        return BlockedEventItem(
          label: (m['label'] as String?) ?? 'App',
          reason: (m['reason'] as String?) ?? 'Blocked',
          timestamp: DateTime.fromMillisecondsSinceEpoch(ts),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> setDndEnabled(bool enabled) async {
    try {
      final res = await _channel.invokeMethod<bool>('setDndEnabled', {'enabled': enabled});
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _channel.invokeMethod('setKeepScreenOn', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<void> updateShieldConfig(Map<String, dynamic> config) async {
    try {
      await _channel.invokeMethod('updateShieldConfig', {
        'configJson': jsonEncode(config),
      });
    } catch (_) {}
  }

  static Future<void> updateTimerNotification({
    required bool active,
    String title = '',
    String subtitle = '',
    bool strict = false,
  }) async {
    try {
      await _channel.invokeMethod('updateTimerNotification', {
        'active': active,
        'title': title,
        'subtitle': subtitle,
        'strict': strict,
      });
    } catch (_) {}
  }

  static Future<List<NativeAppInfo>> getInstalledApps() async {
    try {
      final list = await _channel.invokeListMethod<dynamic>('getInstalledApps');
      if (list == null) return [];
      return list
          .map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return NativeAppInfo(
              packageName: (m['packageName'] as String?) ?? '',
              appName: (m['appName'] as String?) ?? '',
              isSystem: (m['isSystem'] as bool?) ?? false,
            );
          })
          .where((a) => a.packageName.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<({bool granted, int totalMinutes, int totalLaunches, List<UsageStatItem> apps})>
      getTodayScreenTime() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getTodayScreenTime');
      if (map == null) {
        return (granted: false, totalMinutes: 0, totalLaunches: 0, apps: <UsageStatItem>[]);
      }
      final rawApps = (map['apps'] as List<dynamic>?) ?? [];
      final apps = rawApps.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return UsageStatItem(
          packageName: (m['packageName'] as String?) ?? '',
          appName: (m['appName'] as String?) ?? '',
          minutes: (m['minutes'] as int?) ?? 0,
          launches: (m['launches'] as int?) ?? 0,
        );
      }).toList();
      return (
        granted: (map['granted'] as bool?) ?? false,
        totalMinutes: (map['totalMinutes'] as int?) ?? 0,
        totalLaunches: (map['totalLaunches'] as int?) ?? 0,
        apps: apps,
      );
    } catch (_) {
      return (granted: false, totalMinutes: 0, totalLaunches: 0, apps: <UsageStatItem>[]);
    }
  }

  static Future<void> setAmbientMix({
    required Map<String, double> volumes,
    required double master,
    required bool play,
  }) async {
    try {
      await _channel.invokeMethod('setAmbientMix', {
        'volumes': volumes,
        'master': master,
        'play': play,
      });
    } catch (_) {}
  }

  static Future<void> shareText(String text, {String title = 'Share'}) async {
    try {
      await _channel.invokeMethod('shareText', {'text': text, 'title': title});
    } catch (_) {}
  }
}
