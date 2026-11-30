import 'package:flutter/services.dart';
import '../models/dashboard_data.dart';
import '../models/installed_app_model.dart';

class NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.doomsblocker.app/control');

  static Future<DashboardData> getDashboardData() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getDashboardData');
      if (res != null) {
        return DashboardData.fromMap(res);
      }
    } catch (e) {
      // ignore
    }
    return DashboardData.initial();
  }

  static Future<bool> updateShortsConfig({
    required int limitMinutes,
    required int lockDurationMinutes,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('updateShortsConfig', {
        'limitMinutes': limitMinutes,
        'lockDurationMinutes': lockDurationMinutes,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> setNephewMode({
    required bool enabled,
    String? pin,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('setNephewMode', {
        'enabled': enabled,
        'pin': pin,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> setKidsMode({
    required bool enabled,
    String? pin,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('setKidsMode', {
        'enabled': enabled,
        'pin': pin,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<List<String>> getEnabledShortFormApps() async {
    try {
      final res = await _channel.invokeListMethod<dynamic>('getEnabledShortFormApps');
      if (res != null) {
        return res.map((e) => e.toString()).toList();
      }
    } catch (e) {
      // ignore
    }
    return const [
      'com.google.android.youtube',
      'com.instagram.android',
    ];
  }

  static Future<bool> setEnabledShortFormApps(List<String> packages) async {
    try {
      final res = await _channel.invokeMethod<bool>('setEnabledShortFormApps', {
        'packages': packages,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> setGameLimitMinutes(int minutes) async {
    try {
      final res = await _channel.invokeMethod<bool>('setGameLimitMinutes', {
        'minutes': minutes,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> setAutoRestrictGames(bool enabled) async {
    try {
      final res = await _channel.invokeMethod<bool>('setAutoRestrictGames', {
        'enabled': enabled,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<List<InstalledAppModel>> getInstalledApps() async {
    try {
      final res = await _channel.invokeListMethod<dynamic>('getInstalledApps');
      if (res != null) {
        return res
            .map((item) => InstalledAppModel.fromMap(item as Map<dynamic, dynamic>))
            .toList();
      }
    } catch (e) {
      // ignore
    }
    return [];
  }

  static Future<bool> toggleRestrictedApp(String packageName) async {
    try {
      final res = await _channel.invokeMethod<bool>('toggleRestrictedApp', {
        'packageName': packageName,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<List<String>> getBlockedChannels() async {
    try {
      final res = await _channel.invokeListMethod<dynamic>('getBlockedChannels');
      if (res != null) {
        return res.map((e) => e.toString()).toList();
      }
    } catch (e) {
      // ignore
    }
    return [];
  }

  static Future<bool> addBlockedChannel(String channel) async {
    try {
      final res = await _channel.invokeMethod<bool>('addBlockedChannel', {
        'channel': channel,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> removeBlockedChannel(String channel) async {
    try {
      final res = await _channel.invokeMethod<bool>('removeBlockedChannel', {
        'channel': channel,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> isPinSet() async {
    try {
      final res = await _channel.invokeMethod<bool>('isPinSet');
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> setPin(String pin) async {
    try {
      final res = await _channel.invokeMethod<bool>('setPin', {'pin': pin});
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> verifyPin(String pin) async {
    try {
      final res = await _channel.invokeMethod<bool>('verifyPin', {'pin': pin});
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> emergencyUnlockYouTube(String pin) async {
    try {
      final res = await _channel.invokeMethod<bool>('emergencyUnlockYouTube', {
        'pin': pin,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> startStudyZone({
    required String zoneName,
    required int durationMinutes,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('startStudyZone', {
        'zoneName': zoneName,
        'durationMinutes': durationMinutes,
      });
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> endStudyZone() async {
    try {
      final res = await _channel.invokeMethod<bool>('endStudyZone');
      return res ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<Map<String, bool>> checkPermissions() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('checkPermissions');
      if (res != null) {
        return {
          'accessibility': res['accessibility'] as bool? ?? false,
          'overlay': res['overlay'] as bool? ?? false,
          'usageStats': res['usageStats'] as bool? ?? false,
          'notification': res['notification'] as bool? ?? false,
        };
      }
    } catch (e) {
      // ignore
    }
    return {
      'accessibility': false,
      'overlay': false,
      'usageStats': false,
      'notification': false,
    };
  }

  static Future<bool> requestNotificationPermission() async {
    try {
      final res = await _channel.invokeMethod<bool>('requestNotificationPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openAppDetailsSettings() async {
    try {
      final res = await _channel.invokeMethod<bool>('openAppDetailsSettings');
      return res ?? false;
    } catch (_) {
      return false;
    }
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

  static Future<void> openUsageStatsSettings() async {
    try {
      await _channel.invokeMethod('openUsageStatsSettings');
    } catch (_) {}
  }

  static Future<String> getDeviceManufacturer() async {
    try {
      final res = await _channel.invokeMethod<String>('getDeviceManufacturer');
      return res ?? '';
    } catch (_) {
      return '';
    }
  }

  static Future<void> openBatteryOptimizationSettings() async {
    try {
      await _channel.invokeMethod('openBatteryOptimizationSettings');
    } catch (_) {}
  }
  static Future<Map<String, dynamic>> checkInAppUpdate() async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('checkInAppUpdate');
      if (res != null) {
        return {
          'hasUpdate': res['hasUpdate'] as bool? ?? false,
          'isImmediateAllowed': res['isImmediateAllowed'] as bool? ?? false,
          'availableVersionCode': res['availableVersionCode'] as int? ?? 0,
          'priority': res['priority'] as int? ?? 0,
          'error': res['error'] as String?,
        };
      }
    } catch (e) {
      // Sideloaded or Play Core not available
    }
    return {
      'hasUpdate': false,
      'isImmediateAllowed': false,
      'availableVersionCode': 0,
      'priority': 0,
    };
  }

  static Future<bool> startImmediateUpdate() async {
    try {
      final res = await _channel.invokeMethod<bool>('startImmediateUpdate');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }
  static Future<bool> isDeviceSecure() async {
    try {
      final res = await _channel.invokeMethod<bool>('isDeviceSecure');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticateDeviceOwner() async {
    try {
      final res = await _channel.invokeMethod<bool>('authenticateDeviceOwner');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isDeviceAdminActive() async {
    try {
      final res = await _channel.invokeMethod<bool>('isDeviceAdminActive');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestDeviceAdmin() async {
    try {
      final res = await _channel.invokeMethod<bool>('requestDeviceAdmin');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> removeDeviceAdmin() async {
    try {
      final res = await _channel.invokeMethod<bool>('removeDeviceAdmin');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> showLocalNotification({
    required String title,
    required String body,
    int id = 2002,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('showLocalNotification', {
        'title': title,
        'body': body,
        'id': id,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String> getAppVersionLabel() async {
    try {
      final res = await _channel.invokeMethod<String>('getAppVersionLabel');
      return res ?? 'Version 1.0.0';
    } catch (_) {
      return 'Version 1.0.0';
    }
  }

  static Future<bool> openExternalUrl(String url) async {
    try {
      final res = await _channel.invokeMethod<bool>('openExternalUrl', {'url': url});
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openSupportEmail({
    required String email,
    required String subject,
    String body = '',
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('openSupportEmail', {
        'email': email,
        'subject': subject,
        'body': body,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }
}