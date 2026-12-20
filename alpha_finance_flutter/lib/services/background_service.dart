import 'dart:ui';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../core/supabase_config.dart';
import '../data/app_database.dart';
import 'finance_notifications.dart';
import 'security_service.dart';
import 'supabase_service.dart';

const String taskPeriodicSync = 'alpha_finance_periodic_sync';
const String taskBillReminder = 'alpha_finance_bill_check';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != taskPeriodicSync && task != taskBillReminder) return true;
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();

    AppDatabase? database;
    try {
      if (task == taskBillReminder && !await FinanceNotifications.enabled(FinanceNotification.bills)) return true;
      final (savedUrl, savedKey) = await SecurityService().getSupabaseConfig();
      final sync = SupabaseSyncService();
      if (!await sync.initialize(
        savedUrl?.isNotEmpty == true ? savedUrl : SupabaseConfig.url,
        savedKey?.isNotEmpty == true ? savedKey : SupabaseConfig.publishableKey,
      )) {
        return false;
      }
      if (task == taskPeriodicSync && sync.currentUser == null) return true;
      final db = AppDatabase();
      database = db;
      if (task == taskPeriodicSync) {
        await sync.syncBidirectional(db);
      } else {
        final identity = sync.currentUser?.id;
        final members = await (db.select(db.familyMembers)..where((member) => member.isActive.equals(true))).get();
        final workspaceIds = members.where((member) => identity == null
          ? member.authUserId.isEmpty && member.syncState != 'SYNCED' && member.role.toLowerCase() == 'owner'
          : member.authUserId == identity).map((member) => member.workspaceId).toSet();
        if (workspaceIds.isNotEmpty) {
          final cutoff = DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch;
          final due = await (db.select(db.billsDebts)..where((bill) =>
            bill.workspaceId.isIn(workspaceIds) & bill.isPaid.equals(false) &
            bill.dueDateMillis.isSmallerOrEqualValue(cutoff))..limit(1)).getSingleOrNull();
          if (due != null) await FinanceNotifications.notify(FinanceNotification.bills);
        }
      }
      return true;
    } catch (_) {
      if (task == taskPeriodicSync) await FinanceNotifications.notify(FinanceNotification.sync);
      return false;
    } finally {
      await database?.close();
    }
  });
}

class BackgroundService {
  static Future<void> initialize() async {
    try {
      await Workmanager().initialize(callbackDispatcher);
      await Workmanager().registerPeriodicTask(
        'alpha_sync_job',
        taskPeriodicSync,
        frequency: const Duration(hours: 6),
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
        ),
      );
      await Workmanager().registerPeriodicTask(
        'alpha_bill_job', taskBillReminder, frequency: const Duration(hours: 24),
        constraints: Constraints(requiresBatteryNotLow: true),
      );
    } catch (_) {
      // Foreground and manual synchronization remain available.
    }
  }
}
