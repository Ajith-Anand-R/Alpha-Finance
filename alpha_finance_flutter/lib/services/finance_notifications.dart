import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum FinanceNotification {
  bills(7021, 'Bill reminders', 'Review due bills in Alpha Finance.'),
  sync(7022, 'Sync status', 'Open Alpha Finance to retry synchronization.'),
  imports(7023, 'Import status', 'Your import is ready in Alpha Finance.');

  const FinanceNotification(this.id, this.label, this.body);
  final int id;
  final String label;
  final String body;
}

class FinanceNotifications {
  static final _preferences = SharedPreferencesAsync();

  static String _key(FinanceNotification type) => 'af_notification_${type.name}';

  static Future<bool> enabled(FinanceNotification type) async =>
      Platform.isAndroid && (await _preferences.getBool(_key(type)) ?? false);

  static Future<FlutterLocalNotificationsPlugin> _plugin() async {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ));
    return plugin;
  }

  static Future<bool> setEnabled(FinanceNotification type, bool enabled) async {
    if (!Platform.isAndroid) return false;
    final plugin = await _plugin();
    if (enabled) {
      final android = plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission() ?? false;
      if (!granted) return false;
    }
    await _preferences.setBool(_key(type), enabled);
    if (!enabled) await plugin.cancel(id: type.id);
    return enabled;
  }

  static Future<void> notify(FinanceNotification type, {bool onceDaily = true}) async {
    try {
      if (!await enabled(type)) return;
      final today = DateTime.now();
      final stamp = '${today.year}-${today.month}-${today.day}';
      final historyKey = '${_key(type)}_last';
      if (onceDaily && await _preferences.getString(historyKey) == stamp) return;
      final plugin = await _plugin();
      await plugin.show(
        id: type.id,
        title: 'Alpha Finance',
        body: type.body,
        notificationDetails: NotificationDetails(android: AndroidNotificationDetails(
          'alpha_${type.name}', type.label,
          visibility: NotificationVisibility.private, importance: Importance.defaultImportance,
        )),
      );
      if (onceDaily) await _preferences.setString(historyKey, stamp);
    } catch (_) {
      // Alerts are optional. A notification error must never affect financial operations.
    }
  }
}
