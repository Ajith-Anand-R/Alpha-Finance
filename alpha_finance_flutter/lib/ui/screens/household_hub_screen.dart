import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart' show Variable;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/domain.dart';
import '../../core/double_entry_engine.dart';
import '../../core/money.dart';
import '../../core/nl_tx_parser.dart';
import '../../core/privacy_engine.dart';
import '../../services/finance_notifications.dart';
import '../../services/ai_service.dart';
import '../../services/export_service.dart';
import '../../services/llama_cpp_tool_model.dart';
import '../../services/security_service.dart';
import '../../services/tool_command_router.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import '../labels.dart';
import '../widgets/alpha_components.dart';
import '../widgets/cloud_host_login.dart';
import '../widgets/quick_add_sheet.dart';
import 'auth_screen.dart';
import 'splitwise_screen.dart';
import 'vault_screen.dart';
import 'receipt_history_screen.dart';

class HouseholdHubScreen extends ConsumerWidget {
  const HouseholdHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(householdSnapshotProvider);
    final isDark = ref.watch(darkModeProvider);
    final masked = ref.watch(privacyMaskedProvider);
    final cloudUser = ref.watch(alphaSyncProvider).currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Hub & Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          // Modern Account & Cloud Sync Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: AlphaTheme.heroGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  child: Icon(
                    cloudUser != null ? Icons.verified_user_rounded : Icons.person_outline_rounded,
                    color: AlphaTheme.goldSoft,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cloudUser?.email ?? 'Offline Local Mode',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        cloudUser != null ? 'Cloud sync and private family sharing active' : 'Sign in anytime for multi-device family sync',
                        style: const TextStyle(color: Color(0xFFB7D6CF), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () {
                    if (cloudUser != null) {
                      _showAlphaCloudDialog(context, ref);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (authCtx) => AuthScreen(
                            onAuthenticated: () => Navigator.pop(authCtx),
                            onContinueOffline: () => Navigator.pop(authCtx),
                          ),
                        ),
                      );
                    }
                  },
                  child: Text(cloudUser != null ? 'Manage' : 'Sign In', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          AlphaGroupCard(
            header: 'Intelligence & Tools',
            children: [
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.auto_awesome_rounded, color: AlphaTheme.violet),
                title: const Text('Alpha AI Assistant & NL Entry', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('Ask queries or type "Spent ₹150 on vegetables"', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _AssistantPage())),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.call_split_rounded, color: AlphaTheme.indigo),
                title: const Text('Shared Expenses (Splitwise)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: Text(
                  snap.splitwise.isAllSettled ? 'All settled up • Equal & % splits' : '${snap.splitwise.simplifiedTransfers.length} settlement transfer(s) pending',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SplitwiseScreen())),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.lock_person_outlined, color: AlphaTheme.emerald),
                title: const Text('Digital Financial Vault', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('AES-256 + HMAC encrypted policies, ITRs & KYC', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VaultScreen())),
              ),
            ],
          ),

          AlphaGroupCard(
            header: 'Household & Money',
            children: [
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: const Text('Receipt history and shopping items'),
                subtitle: const Text('Open the last bill from each shop'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReceiptHistoryScreen())),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.payments_outlined, color: AlphaTheme.incomeTeal),
                title: const Text('Cash Management & Reconciliation', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: Text('Remaining cash: ${snap.summary.cashInHand.formatIndian(masked: masked)}', style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _CashPage())),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.account_balance_outlined, color: AlphaTheme.indigo),
                title: const Text('Accounts & Credit Cards', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('Manage banks, UPI wallets, cards & loans', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _AccountsPage())),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.family_restroom_rounded, color: AlphaTheme.gold),
                title: const Text('Family Workspaces & Invites', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: Text('${snap.members.length} active member(s) • Roles & invite codes', style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showMembersSheet(context, ref),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.qr_code_2_rounded, color: AlphaTheme.emerald),
                title: const Text('Join Family with Invite Code', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('Redeem a one-time AF-XXXX invite code', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showJoinInviteDialog(context, ref),
              ),
            ],
          ),

          _SharedMonthlyTotals(workspaceId: snap.workspaceId, masked: masked),
          AlphaGroupCard(
            header: 'Security & Cloud Sync',
            children: [
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.cloud_sync_outlined, color: AlphaTheme.indigo),
                title: const Text('Alpha Cloud Auth & Sync', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('Rust server • Encrypted transport • Private workspace access', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showAlphaCloudDialog(context, ref),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.security_outlined, color: AlphaTheme.coral),
                title: const Text('Security, Cloud AI & Backup', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('Biometrics, PIN, FLAG_SECURE, AFBK2 backups', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showSecuritySheet(context, ref),
              ),
            ],
          ),

          AlphaGroupCard(
            header: 'Preferences & Export',
            children: [
              SwitchListTile(
                secondary: const AlphaIconBadge(icon: Icons.dark_mode_outlined, color: AlphaTheme.slate),
                title: const Text('Dark Theme (AMOLED-tuned)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                value: isDark,
                onChanged: (v) async {
                  ref.read(darkModeProvider.notifier).set(v);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('af_dark_mode', v);
                },
              ),
              SwitchListTile(
                secondary: const AlphaIconBadge(icon: Icons.visibility_off_outlined, color: AlphaTheme.slate),
                title: const Text('Privacy Mask Amounts', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                value: masked,
                onChanged: (v) => ref.read(privacyMaskedProvider.notifier).set(v),
              ),
              ListTile(
                leading: const Icon(Icons.contrast),
                title: Text(FinanceLabel.amoled.of(context)),
                trailing: Switch(
                  value: ref.watch(amoledModeProvider),
                  onChanged: isDark ? (enabled) async {
                    ref.read(amoledModeProvider.notifier).set(enabled);
                    final preferences = await SharedPreferences.getInstance();
                    await preferences.setBool('af_amoled', enabled);
                  } : null,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(FinanceLabel.language.of(context)),
                trailing: DropdownButton<String>(
                  value: ref.watch(languageProvider),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'ta', child: Text('தமிழ்')),
                  ],
                  onChanged: (language) async {
                    if (language == null) return;
                    ref.read(languageProvider.notifier).set(language);
                    final preferences = await SharedPreferences.getInstance();
                    await preferences.setString('af_language', language);
                  },
                ),
              ),
              ListTile(
                leading: const AlphaIconBadge(icon: Icons.download_outlined, color: AlphaTheme.emerald),
                title: const Text('Export Report', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                subtitle: const Text('PDF, Excel 6-Sheet (.xlsx) or CSV', style: TextStyle(fontSize: 12)),
                trailing: PopupMenuButton<String>(
                  onSelected: (fmt) {
                    final invs = snap.visibleInvestments
                          .map((i) => ExportInvestmentRow(
                              name: i.name,
                              type: InvestmentType.fromName(i.type).displayName,
                              quantity: i.quantity,
                              costTotal: Money((i.quantity * i.avgBuyPricePaise).round()),
                              currentTotal: Money((i.quantity * i.currentPricePaise).round()),
                            ))
                        .toList();
                    ExportService.exportAndShare(
                      format: fmt,
                      workspaceName: snap.workspaceName,
                      summary: ref.read(reportingSummaryProvider),
                      entries: ref.read(reportEntriesProvider),
                        periodLabel: ref.read(reportPeriodLabelProvider),
                      memberNames: snap.memberNames,
                      investments: invs,
                      splitwise: snap.splitwise,
                      healthScore: ref.read(reportingPeriodProvider) == null ? snap.aiReport.healthScore.score : null,
                    );
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'pdf', child: Text('PDF Report')),
                    PopupMenuItem(value: 'xlsx', child: Text('Excel 6-Sheet Workbook (.xlsx)')),
                    PopupMenuItem(value: 'csv', child: Text('CSV (UTF-8)')),
                  ],
                ),
              ),
              if (cloudUser != null)
                ListTile(
                  leading: const AlphaIconBadge(icon: Icons.logout_rounded, color: AlphaTheme.coral),
                  title: const Text('Sign Out of Cloud Sync', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: AlphaTheme.coral)),
                  subtitle: const Text('Local data stays safe on this device', style: TextStyle(fontSize: 12)),
                  onTap: () async {
                    await ref.read(alphaSyncProvider).signOut();
                    ref.invalidate(householdSnapshotProvider);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('af_auth_choice_done', false);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signed out. Local data remains available offline.')));
                    }
                  },
                ),
              if (cloudUser != null)
                ListTile(
                  leading: const AlphaIconBadge(icon: Icons.person_remove_outlined, color: AlphaTheme.coral),
                  title: const Text('Delete Cloud Account'),
                  onTap: () => _confirmCloudDeletion(context, ref),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showJoinInviteDialog(BuildContext context, WidgetRef ref) {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Join Family Workspace'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter the one-time invite code shared by your family owner. Requires signing in to Alpha Cloud first.', style: TextStyle(fontSize: 12.5)),
            const SizedBox(height: 12),
            TextField(
              controller: codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Invite Code', hintText: 'AF-XXXX-XXXX-XXXX-XXXX'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Your Display Name', hintText: 'e.g., Priya'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              try {
                final res = await ref.read(alphaSyncProvider).acceptInvitation(
                      codeCtrl.text,
                      nameCtrl.text.isEmpty ? 'Family Member' : nameCtrl.text,
                    );
                await ref.read(alphaSyncProvider).syncWithRetry(ref.read(databaseProvider));
                final wsId = res['workspace_id']?.toString();
                if (wsId != null) {
                  ref.read(activeWorkspaceIdProvider.notifier).set(wsId);
                }
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Joined family workspace as ${res['role']}!')),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not join: $e')),
                  );
                }
              }
            },
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }

  Future<void> _revokeCloudInvite(BuildContext context, WidgetRef ref, String workspaceId) async {
    final code = TextEditingController();
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Revoke invitation'),
      content: TextField(controller: code, obscureText: true,
        decoration: const InputDecoration(labelText: 'One-time invite code')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () async {
          try {
            final revoked = await ref.read(alphaSyncProvider).revokeInvitation(workspaceId, code.text);
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(revoked ? 'Invitation revoked.' : 'Invitation not found or already used.')));
            }
          } catch (_) {
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
              const SnackBar(content: Text('Could not revoke invitation. Check your connection and role.')));
            }
          }
        }, child: const Text('Revoke')),
      ],
    ));
    code.dispose();
  }

  void _showMembersSheet(BuildContext context, WidgetRef ref) {
    final snap = ref.read(householdSnapshotProvider);
    final nameCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Spouse');
    final wsCtrl = TextEditingController(text: 'Parents Household');
    final inviteCtrl = TextEditingController();
    var role = WorkspaceRole.editor;
    var inviteRole = WorkspaceRole.editor;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) => Consumer(
        builder: (ctx, sheetRef, _) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Household Members & Permissions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  for (final m in snap.members)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${m.name} (${m.relationship})'),
                      subtitle: Text('Role: ${m.role.toUpperCase()}'),
                      trailing: Text((snap.summary.expenseByMember[m.id] ?? Money.zero).formatIndian(), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  const Divider(),
                  const Text('Invite-Based Membership (Hashed Token)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const Text('Generates a one-time code; only its SHA-256 hash is stored.', style: TextStyle(fontSize: 11)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(child: TextField(controller: inviteCtrl, decoration: const InputDecoration(labelText: 'Email or Label', border: OutlineInputBorder(), isDense: true))),
                    const SizedBox(width: 8),
                    DropdownButton<WorkspaceRole>(
                      value: inviteRole,
                      items: [for (final r in [WorkspaceRole.admin, WorkspaceRole.editor, WorkspaceRole.viewer]) DropdownMenuItem(value: r, child: Text(r.displayName, style: const TextStyle(fontSize: 12)))],
                      onChanged: (v) => setSheetState(() => inviteRole = v ?? inviteRole),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.mail_outline, size: 18),
                      label: const Text('Generate One-Time Invite Code'),
                      onPressed: () async {
                        if (inviteCtrl.text.trim().isEmpty) return;
                        String code;
                        try {
                          code = await ref.read(alphaSyncProvider).createInvitation(snap.workspaceId, inviteRole.name);
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Sync this workspace and sign in as its owner first.')));
                          }
                          return;
                        }
                        inviteCtrl.clear();
                        if (ctx.mounted) {
                          showDialog(
                            context: ctx,
                            builder: (dCtx) => AlertDialog(
                              title: const Text('One-Time Invite Code'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Share securely. This plaintext code will NOT be shown again:', style: TextStyle(fontSize: 12)),
                                  const SizedBox(height: 10),
                                  SelectableText(code, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                                ],
                              ),
                              actions: [
                                TextButton.icon(
                                  icon: const Icon(Icons.copy, size: 16),
                                  label: const Text('Copy'),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: code));
                                    Navigator.pop(dCtx);
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invite code copied!')));
                                  },
                                ),
                                FilledButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Done')),
                              ],
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.block),
                    label: const Text('Revoke cloud invite code'),
                    onPressed: () => _revokeCloudInvite(ctx, sheetRef, snap.workspaceId),
                  ),
                  const Divider(),
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Add Member Name', border: OutlineInputBorder(), isDense: true)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: relCtrl, decoration: const InputDecoration(labelText: 'Relationship', border: OutlineInputBorder(), isDense: true))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<WorkspaceRole>(
                        initialValue: role,
                        decoration: const InputDecoration(labelText: 'Role', border: OutlineInputBorder(), isDense: true),
                        items: [for (final r in WorkspaceRole.values) DropdownMenuItem(value: r, child: Text(r.displayName))],
                        onChanged: (v) => setSheetState(() => role = v ?? role),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (nameCtrl.text.trim().isNotEmpty) {
                          ref.read(repositoryProvider).addMember(snap.workspaceId, nameCtrl.text.trim(), role, relCtrl.text.trim(), Money.zero);
                          Navigator.pop(ctx);
                        }
                      },
                      child: const Text('Add Household Member'),
                    ),
                  ),
                  const Divider(),
                  Row(children: [
                    Expanded(child: TextField(controller: wsCtrl, decoration: const InputDecoration(labelText: 'New Family Workspace', border: OutlineInputBorder(), isDense: true))),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        final id = await ref.read(repositoryProvider).createFamilyWorkspace(wsCtrl.text, snap.members.firstOrNull?.name ?? 'Owner');
                        ref.read(activeWorkspaceIdProvider.notifier).set(id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Create'),
                    ),
                  ]),
                ],
              ),
            ),
          );
        },
      )),
    );
  }

  void _showAlphaCloudDialog(BuildContext context, WidgetRef ref) {
    final service = ref.read(alphaSyncProvider);
    if (service.currentUser == null) {
      Navigator.push(context, MaterialPageRoute(builder: (ctx) => AuthScreen(
        onAuthenticated: () => Navigator.pop(ctx),
        onContinueOffline: () => Navigator.pop(ctx),
      )));
      return;
    }
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Alpha Cloud Sync'),
      content: Text('Signed in as ${service.currentUser!.email}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        TextButton(onPressed: () async {
          Navigator.pop(ctx);
          await showCloudHostLogin(context, ref);
        }, child: const Text('Reconnect host')),
        TextButton(onPressed: () async {
          Navigator.pop(ctx);
          final ws = ref.read(activeWorkspaceIdProvider);
          final confirmed = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
            title: const Text('Migrate this workspace?'),
            content: const Text('This links the selected local owner workspace to your Alpha Cloud account and uploads its records. Export a backup first. Other members must be invited again.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Migrate')),
            ],
          ));
          if (confirmed != true || !context.mounted) return;
          try {
            await service.migrateLocalOwners(ref.read(databaseProvider), workspaceId: ws);
            final report = await service.syncWithRetry(ref.read(databaseProvider));
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(report.message)));
          } catch (_) {
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Migration failed. Local data remains on this device.')));
          }
        }, child: const Text('Migrate local workspace')),
        FilledButton(onPressed: () async {
          Navigator.pop(ctx);
          final report = await service.syncWithRetry(ref.read(databaseProvider));
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(report.message)));
        }, child: const Text('Sync now')),
      ],
    ));
  }

  Future<void> _confirmCloudDeletion(BuildContext context, WidgetRef ref) async {
    final service = ref.read(alphaSyncProvider);
    final originalUser = service.currentUser?.id;
    if (originalUser == null) return;
    var phrase = '';
    var deleting = false;
    String? error;
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, update) => PopScope(
          canPop: !deleting,
          child: AlertDialog(
            title: const Text('Delete cloud account?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('This permanently deletes your sign-in and can remove household workspaces '
                    'you own from Alpha Cloud. Local records and exported backups remain on your devices.'),
                const SizedBox(height: 12),
                TextField(
                  enabled: !deleting,
                  decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
                  onChanged: (value) => update(() => phrase = value),
                ),
                if (error != null) Text(error!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
                if (deleting) const LinearProgressIndicator(),
              ],
            ),
            actions: [
              TextButton(onPressed: deleting ? null : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel')),
              FilledButton(
                onPressed: deleting || phrase != 'DELETE' ? null : () async {
                  if (service.currentUser?.id != originalUser) {
                    update(() => error = 'The signed-in account changed. Close this dialog and try again.');
                    return;
                  }
                  update(() { deleting = true; error = null; });
                  try {
                    await service.deleteCloudAccount();
                    if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                  } catch (_) {
                    if (dialogContext.mounted) {
                      update(() {
                      deleting = false;
                      error = 'Account deletion was not confirmed. Check your connection and session.';
                    });
                    }
                  }
                },
                child: const Text('Permanently delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (deleted != true || !context.mounted) return;
    try {
      await service.signOut();
    } catch (_) {
      // The server may already have revoked the session.
    }
    if (!context.mounted) return;
    ref.invalidate(householdSnapshotProvider);
    ref.read(authChoiceDoneProvider.notifier).set(false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('af_auth_choice_done', false);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cloud account deleted.')));
    }
  }

  void _showSecuritySheet(BuildContext context, WidgetRef ref) {
    final sec = ref.read(securityProvider);
    final pinCtrl = TextEditingController();
    final gemCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Security, Cloud AI Consent & Backups', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              for (final type in FinanceNotification.values)
                FutureBuilder<bool>(
                  future: FinanceNotifications.enabled(type),
                  builder: (_, snapshot) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(type.label),
                    value: snapshot.data ?? false,
                    onChanged: snapshot.hasData ? (value) async {
                      try {
                        final enabled = await FinanceNotifications.setEnabled(type, value);
                        if (ctx.mounted && value && !enabled) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('Enable notification permission in Android settings.')),
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (_) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Notification settings are unavailable.')),
                        );
                        }
                      }
                    } : null,
                  ),
                ),

              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Enable Biometrics'),
                    onPressed: () async {
                      final ok = await sec.canUseBiometrics();
                      await sec.setBiometricEnabled(ok);
                      if (ctx.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Biometric lock enabled!' : 'No biometric enrolled on device.')));
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.screenshot_monitor),
                    label: const Text('Toggle FLAG_SECURE'),
                    onPressed: () async {
                      final cur = await sec.isFlagSecureEnabled();
                      await sec.setFlagSecure(!cur);
                      if (ctx.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(!cur ? 'Screenshots blocked.' : 'Screenshots allowed.')));
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: pinCtrl, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(labelText: 'Set 4-digit PIN', counterText: '', isDense: true, border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    if (!RegExp(r'^\d{4}$').hasMatch(pinCtrl.text)) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter exactly 4 digits for PIN.')));
                      return;
                    }
                    await sec.savePin(pinCtrl.text);
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('4-digit PIN saved securely.')));
                    }
                  },
                  child: const Text('Save'),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: gemCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Optional Gemini API Key', isDense: true, border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                FilledButton(onPressed: () { sec.setGeminiApiKey(gemCtrl.text); Navigator.pop(ctx); }, child: const Text('Save')),
              ]),
              FutureBuilder<bool>(
                future: sec.isCloudAiConsentEnabled(),
                builder: (_, s) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cloud AI Consent (Gemini)', style: TextStyle(fontSize: 13)),
                  subtitle: const Text('Use “Ask Gemini:” for general questions. Only that question is sent.', style: TextStyle(fontSize: 11)),
                  value: s.data ?? false,
                  onChanged: (v) async {
                    await sec.setCloudAiConsentEnabled(v);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.verified_user_outlined),
                label: const Text('Verify SHA-256 Audit Chain'),
                onPressed: () async {
                  final (ok, cnt) = await ref.read(repositoryProvider).verifyAuditIntegrity();
                  if (ctx.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'VERIFIED: $cnt hash-chained records intact.' : 'WARNING: Integrity mismatch!')));
                },
              ),
              const SizedBox(height: 8),
              TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Backup Passphrase (min 6 chars)', isDense: true, border: OutlineInputBorder())),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.enhanced_encryption_outlined),
                    label: const Text('Export .afbak'),
                    onPressed: () async {
                      if (passCtrl.text.length < 6) return;
                      final raw = await ref.read(repositoryProvider).exportDatabaseJson();
                      final encrypted = SecurityService.encryptJsonBackup(raw, passCtrl.text);
                      final dir = await getTemporaryDirectory();
                      final file = File('${dir.path}/AlphaFinance_${DateTime.now().millisecondsSinceEpoch}.afbak');
                      await file.writeAsBytes(utf8.encode(encrypted));
                      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'Alpha Finance Encrypted Backup'));
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.restore),
                    label: const Text('Restore .afbak'),
                    onPressed: () async {
                      if (passCtrl.text.length < 6) return;
                      try {
                        final picked = await FilePicker.pickFiles();
                        if (picked.isEmpty || picked.first.path == null) return;
                        final content = await File(picked.first.path!).readAsString();
                        final jsonStr = SecurityService.decryptJsonBackup(content, passCtrl.text);
                        await ref.read(repositoryProvider).restoreDatabaseJson(jsonStr);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup verified & restored atomically!')));
                        }
                      } catch (e) {
                        if (ctx.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restore failed: $e')));
                      }
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              TextButton.icon(
                icon: const Icon(Icons.delete_forever, color: AlphaTheme.coral),
                label: const Text('Permanently Wipe All Local Data', style: TextStyle(color: AlphaTheme.coral)),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Permanently Wipe All Data?'),
                      content: const Text('This deletes ALL local accounts, transactions, vault metadata, PIN, and preferences. Export an encrypted .afbak backup first if you need recovery.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Cancel')),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: AlphaTheme.coral),
                          onPressed: () => Navigator.pop(dCtx, true),
                          child: const Text('Wipe Everything'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                  await ref.read(databaseProvider).wipeAllData();
                  await sec.clearAll();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SharedMonthlyTotals extends ConsumerWidget {
  final String workspaceId;
  final bool masked;
  const _SharedMonthlyTotals({required this.workspaceId, required this.masked});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(alphaSyncProvider);
    return StreamBuilder<int>(
      stream: service.summaryChanges,
      builder: (context, _) {
        final rows = service.summariesFor(workspaceId);
        if (rows.isEmpty || service.currentUser == null) return const SizedBox.shrink();
        return AlphaGroupCard(
          header: 'Shared monthly totals',
          children: [
            for (final row in rows)
              ListTile(
                title: Text('${row['monthUtc']} UTC'),
                subtitle: Text(
                  'Income ${Money(row['incomePaise'] as int).formatIndian(masked: masked)} · '
                  'Expenses ${Money(row['expensePaise'] as int).formatIndian(masked: masked)}',
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CashPage extends ConsumerWidget {
  const _CashPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(householdSnapshotProvider);
    final masked = ref.watch(privacyMaskedProvider);
    final cashAccIds = snap.accounts.where((a) => a.isDefaultCash).map((a) => a.id).toSet();
    final cashEntries = snap.entries.where((e) => e.lines.any((l) => cashAccIds.contains(l.accountId))).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Cash Management')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(colors: [AlphaTheme.emeraldDeep, AlphaTheme.emerald]),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('REMAINING CASH IN HAND', style: TextStyle(color: Colors.white70, fontSize: 11)),
                Text(snap.summary.cashInHand.formatIndian(masked: masked), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('ATM withdrawals move Bank → Cash with zero double-counting.', style: TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: FilledButton(onPressed: () => showQuickAddSheet(context, ref, initialKind: TransactionKind.cashWithdrawal), child: const Text('ATM Withdrawal'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(onPressed: () => showQuickAddSheet(context, ref, initialKind: TransactionKind.cashDeposit), child: const Text('Cash Deposit'))),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.balance),
            label: const Text('Reconcile Physical Cash Count'),
            onPressed: () => _showReconcileCashDialog(context, ref, snap),
          ),
          const SizedBox(height: 12),
          Text('Cash Ledger (${cashEntries.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
          for (final e in cashEntries)
            Card(
              child: ListTile(
                title: Text(e.merchant.isNotEmpty ? e.merchant : e.title),
                subtitle: Text(e.kind.displayName),
                trailing: Text(e.amount.formatIndian(masked: masked), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showReconcileCashDialog(BuildContext context, WidgetRef ref, HouseholdSnapshot snap) async {
    final wallets = snap.accounts.where((account) => account.type == AccountType.cashInHand &&
        account.workspaceId == snap.workspaceId &&
        snap.ownsRecord(snap.accountPrivacyMeta[account.id] ?? const PrivacyMeta(ownerMemberId: ''),
            account.workspaceId)).toList();
    if (wallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a cash wallet first.')));
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final balances = DoubleEntryEngine.computeAccountBalances(
      wallets, snap.aggregateEntries.where((entry) => entry.timestampMillis <= now).toList(),
    );
    var selected = wallets.first.id;
    var input = '';
    var busy = false;
    String? error;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
        final expected = balances[selected] ?? Money.zero;
        final counted = Money.parseOrNull(input);
        return AlertDialog(
          title: const Text('Cash Reconciliation'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              initialValue: selected,
              decoration: const InputDecoration(labelText: 'Cash wallet'),
              items: [for (final wallet in wallets) DropdownMenuItem(value: wallet.id, child: Text(wallet.name))],
              onChanged: busy ? null : (value) => update(() => selected = value ?? selected),
            ),
            const SizedBox(height: 12),
            Text('Recorded balance: ${expected.formatIndian(showDecimals: true)}'),
            TextField(
              enabled: !busy,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Actual counted cash (₹)'),
              onChanged: (value) => update(() => input = value),
            ),
            if (error != null) Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
          ]),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: busy || counted == null || counted.isNegative ? null : () async {
                update(() { busy = true; error = null; });
                try {
                  final change = await ref.read(repositoryProvider).reconcileCash(
                    accountId: selected, counted: counted, expected: expected,
                    memberId: snap.viewerMemberId.isEmpty ? null : snap.viewerMemberId,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(change.isZero ? 'Cash matches the ledger.' :
                        'Recorded cash adjustment: ${change.formatIndian(showSign: true)}'),
                  ));
                  }
                } on StateError catch (e) {
                  if (ctx.mounted) update(() { busy = false; error = e.message; });
                } catch (_) {
                  if (ctx.mounted) update(() { busy = false; error = 'Could not save the adjustment.'; });
                }
              },
              child: const Text('Reconcile'),
            ),
          ],
        );
      }),
    );
  }
}

class _AccountsPage extends ConsumerWidget {
  const _AccountsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(householdSnapshotProvider);
    final masked = ref.watch(privacyMaskedProvider);
    final balMap = DoubleEntryEngine.computeAccountBalances(snap.accounts, snap.entries);
    final visible = snap.accounts.where((a) => a.type != AccountType.expenseCategory && a.type != AccountType.incomeCategory && a.type != AccountType.openingEquity).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts & Cards'),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: () => _addAccountDialog(context, ref, snap.workspaceId))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final a in visible)
            Builder(builder: (_) {
              final meta = snap.accountPrivacyMeta[a.id] ?? const PrivacyMeta(ownerMemberId: '');
              final vis = meta.visibility;
              return Card(
                child: ListTile(
                  title: Row(
                    children: [
                      Expanded(child: Text(a.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                      if (vis != VisibilityLevel.fullyShared)
                        Icon(
                          vis == VisibilityLevel.privateOnly ? Icons.lock : Icons.visibility_outlined,
                          size: 14,
                          color: vis == VisibilityLevel.privateOnly ? AlphaTheme.coral : AlphaTheme.gold,
                        ),
                    ],
                  ),
                  subtitle: Text('${a.type.displayName}${a.lastFourDigits.isNotEmpty ? ' • •••• ${a.lastFourDigits}' : ''} • ${vis.displayName}'),
                  trailing: Text(
                    (balMap[a.id] ?? Money.zero).formatIndian(masked: masked),
                    style: TextStyle(fontWeight: FontWeight.bold, color: a.group == AccountGroup.liability ? AlphaTheme.coral : AlphaTheme.incomeTeal),
                  ),
                  onTap: () => _showAccountPrivacyDialog(context, ref, a, meta, snap),
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showAccountPrivacyDialog(BuildContext context, WidgetRef ref, LedgerAccountModel a, PrivacyMeta meta, HouseholdSnapshot snap) {
    final isOwner = snap.ownsRecord(meta, a.workspaceId);
    if (!isOwner) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Only the account owner can change visibility settings.')));
      return;
    }
    var vis = meta.visibility;
    final shared = Set<String>.from(meta.sharedWithMemberIds);
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Privacy: ${a.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hidden accounts are excluded from family dashboards, totals, search, AI & exports.', style: TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                for (final v in VisibilityLevel.values)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(vis == v ? Icons.radio_button_checked : Icons.radio_button_off, color: vis == v ? AlphaTheme.emerald : null),
                    title: Text(v.displayName, style: const TextStyle(fontSize: 13)),
                    subtitle: Text(v.description, style: const TextStyle(fontSize: 11)),
                    onTap: () => setState(() => vis = v),
                  ),
                if (vis == VisibilityLevel.selective && snap.members.length > 1)
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final m in snap.members.where((m) => m.workspaceId == a.workspaceId && m.id != meta.ownerMemberId && m.authUserId != meta.ownerMemberId))
                        FilterChip(
                          label: Text(m.name),
                          selected: shared.contains(m.id) || (m.authUserId.isNotEmpty && shared.contains(m.authUserId)),
                          onSelected: (sel) => setState(() => sel ? shared.add(m.id) : shared.remove(m.id)),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                ref.read(repositoryProvider).updateAccountPrivacy(
                      accountId: a.id,
                      visibility: vis,
                      sharedWithMemberIds: vis == VisibilityLevel.selective ? shared : const {},
                    );
                Navigator.pop(ctx);
              },
              child: const Text('Save Privacy'),
            ),
          ],
        ),
      ),
    );
  }

  void _addAccountDialog(BuildContext context, WidgetRef ref, String wsId) {
    final name = TextEditingController(), inst = TextEditingController(), last4 = TextEditingController(), lim = TextEditingController();
    var type = AccountType.bankSavings;
    var vis = VisibilityLevel.fullyShared;
    final ownerId = ref.read(householdSnapshotProvider).viewerMemberId;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Ledger Account'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Account Name')),
            DropdownButtonFormField<AccountType>(
              initialValue: type,
              items: [for (final t in [AccountType.bankSavings, AccountType.bankCurrent, AccountType.cashInHand, AccountType.upiWallet, AccountType.creditCard, AccountType.loan, AccountType.fixedDeposit, AccountType.epfPpf]) DropdownMenuItem(value: t, child: Text(t.displayName))],
              onChanged: (v) => type = v ?? type,
            ),
            DropdownButtonFormField<VisibilityLevel>(
              initialValue: vis,
              decoration: const InputDecoration(labelText: 'Privacy Visibility'),
              items: [for (final v in VisibilityLevel.values) DropdownMenuItem(value: v, child: Text(v.displayName))],
              onChanged: (v) => vis = v ?? vis,
            ),
            TextField(controller: inst, decoration: const InputDecoration(labelText: 'Bank / Institution')),
            TextField(controller: last4, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(labelText: 'Last 4 Digits Only')),
            TextField(controller: lim, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Credit Limit (₹, if card)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isNotEmpty) {
                ref.read(repositoryProvider).addAccount(
                      workspaceId: wsId,
                      name: name.text.trim(),
                      type: type,
                      institution: inst.text.trim(),
                      lastFourDigits: last4.text.trim(),
                      creditLimit: Money.parseOrNull(lim.text) ?? Money.zero,
                      ownerMemberId: ownerId,
                      visibility: vis,
                    );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _AssistantPage extends ConsumerStatefulWidget {
  const _AssistantPage();

  @override
  ConsumerState<_AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<_AssistantPage> {
  static const _voiceChannel = MethodChannel('com.alphafinance/offline-voice');
  bool listening = false;

  Future<void> _dictate() async {
    if (listening || thinking) return;
    setState(() => listening = true);
    try {
      final text = await _voiceChannel.invokeMethod<String>('listen', {
        'language': ref.read(languageProvider),
      });
      if (mounted && text != null && text.trim().isNotEmpty) {
        ctrl.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
      }
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.code == 'permission'
            ? 'Allow microphone access to dictate a draft.'
            : 'On-device speech is unavailable or did not recognize the request. You can type it instead.'),
      ));
      }
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('On-device speech is available on compatible Android phones.')),
      );
      }
    } finally {
      if (mounted) setState(() => listening = false);
    }
  }

  static const _welcome =
      'Namaste! Try natural entries & tasks like:\n• "snacks today 120 from gpay"\n• "set grocery budget 8000"\n• "add goal laptop 60000"\n• "last time milk price" / "my budgets"\nEvery action asks for confirmation before saving.';

  final ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final messages = <(bool isUser, String text)>[
    (false, _welcome),
  ];
  String _historyScope = '';
  bool _loadingHistory = true;
  AssistantTaskDraft? pendingTask;
  bool thinking = false;

  String _currentScope() {
    final workspace = ref.read(householdSnapshotProvider).workspaceId;
    final user = ref.read(alphaSyncProvider).currentUser?.id ?? 'offline';
    return '$user/$workspace';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadHistory();
      _initLocalModel();
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadHistory() async {
    final scope = _currentScope();
    final db = ref.read(databaseProvider);
    final rows = await db.customSelect(
      'SELECT is_user, text FROM assistant_messages WHERE scope=? ORDER BY id DESC LIMIT 200',
      variables: [Variable(scope)],
    ).get();
    if (!mounted) return;
    setState(() {
      _historyScope = scope;
      _loadingHistory = false;
      messages
        ..clear()
        ..add((false, _welcome));
      for (final r in rows.reversed) {
        messages.add((r.read<int>('is_user') == 1, r.read<String>('text')));
      }
    });
    _scrollToBottom();
  }

  Future<void> _appendMessage(bool isUser, String text) async {
    final scope = _historyScope.isEmpty ? _currentScope() : _historyScope;
    setState(() => messages.add((isUser, text)));
    _scrollToBottom();
    try {
      final db = ref.read(databaseProvider);
      await db.customStatement(
        'INSERT INTO assistant_messages(scope,is_user,text,created_at) VALUES(?,?,?,?)',
        [scope, isUser ? 1 : 0, text, DateTime.now().millisecondsSinceEpoch],
      );
      await db.customStatement(
        'DELETE FROM assistant_messages WHERE scope=? AND id NOT IN (SELECT id FROM assistant_messages WHERE scope=? ORDER BY id DESC LIMIT 200)',
        [scope, scope],
      );
    } catch (_) {
      // Keep UI responsive even if local history persistence fails.
    }
  }

  Future<void> _clearHistory() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear assistant history?'),
        content: const Text('This removes your saved chat messages for this workspace only. Your ledger records are untouched.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final scope = _historyScope.isEmpty ? _currentScope() : _historyScope;
    await ref.read(databaseProvider).customStatement(
      'DELETE FROM assistant_messages WHERE scope=?',
      [scope],
    );
    if (mounted) {
      setState(() {
        pendingTask = null;
        messages
          ..clear()
          ..add((false, _welcome));
      });
    }
  }

  LedgerAccountModel? _resolvePaymentAccount(
    HouseholdSnapshot snapshot,
    NaturalLanguageTxDraft draft,
  ) {
    final accounts = snapshot.accounts
        .where((account) => account.workspaceId == snapshot.workspaceId)
        .toList();
    final hint = draft.accountHint?.toLowerCase();
    if (hint != null && hint.isNotEmpty) {
      final byName = accounts
          .where((a) =>
              a.group == AccountGroup.asset &&
              a.name.toLowerCase().contains(hint))
          .firstOrNull;
      if (byName != null) {
        return byName;
      }
      if (hint == 'gpay' || hint == 'googlepay' || hint == 'phonepe' || hint == 'paytm') {
        final upi = accounts
            .where((a) => a.type == AccountType.upiWallet)
            .firstOrNull;
        if (upi != null) {
          return upi;
        }
      }
    }
    final cash = accounts.where((a) => a.isDefaultCash).firstOrNull ??
        accounts.where((a) => a.type == AccountType.cashInHand).firstOrNull;
    final bank = accounts
        .where((a) =>
            a.type == AccountType.bankSavings ||
            a.type == AccountType.bankCurrent)
        .firstOrNull;
    final card =
        accounts.where((a) => a.type == AccountType.creditCard).firstOrNull;
    return switch (draft.paymentMethod) {
      PaymentMethod.cash => cash,
      PaymentMethod.creditCard => card,
      _ => bank ?? accounts.where((a) => a.type == AccountType.upiWallet).firstOrNull,
    };
  }

  final _localModel = LlamaCppToolModel();
  late final _router = ToolCommandRouter(model: _localModel);
  LocalGgufModelRecord? _savedModel;

  Future<void> _initLocalModel() async {
    final saved = await LocalModelStore.loadSaved();
    final st = await _localModel.refreshStatus();
    if (!mounted) return;
    setState(() => _savedModel = saved);
    if (st.loaded && saved == null) {
      await _localModel.unloadModel();
    }
  }

  Future<void> _showLocalModelSheet() async {
    var status = await _localModel.refreshStatus();
    var saved = await LocalModelStore.loadSaved();
    var busy = false;
    String? error;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Local AI Model (GGUF)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(status.note, style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 8),
              Text(
                'Runtime: ${status.runtime} • Loaded: ${status.loaded ? "Yes" : "No"} • mmap: on\n'
                'All totals, balances, and budgets always run in Rust. Writes always ask confirmation.',
                style: const TextStyle(fontSize: 11.5),
              ),
              if (saved != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.memory_rounded),
                    title: Text(saved!.displayName),
                    subtitle: Text(
                      '${saved!.formattedSize} • n_ctx ${saved!.contextTokens}'
                      '${saved!.sha256Digest.isNotEmpty ? "\nSHA-256: ${saved!.sha256Digest.substring(0, 16)}…" : ""}',
                    ),
                  ),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: const TextStyle(color: AlphaTheme.coral, fontSize: 12)),
              ],
              const SizedBox(height: 12),
              if (busy) const LinearProgressIndicator(),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Import .gguf model'),
                    onPressed: busy
                        ? null
                        : () async {
                            final picked = await FilePicker.pickFiles(type: FileType.any);
                            if (picked.isEmpty || picked.first.path == null) return;
                            update(() { busy = true; error = null; });
                            try {
                              final record = await LocalModelStore.importLocalFile(
                                picked.first.path!,
                                picked.first.name,
                              );
                              final st = await _localModel.loadModel(record);
                              saved = record;
                              status = st;
                              if (mounted) setState(() => _savedModel = record);
                            } catch (e) {
                              error = e.toString();
                            } finally {
                              update(() => busy = false);
                            }
                          },
                  ),
                  if (saved != null && !status.loaded)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Load'),
                      onPressed: busy
                          ? null
                          : () async {
                              update(() { busy = true; error = null; });
                              try {
                                status = await _localModel.loadModel(saved!);
                              } catch (e) {
                                error = e.toString();
                              } finally {
                                update(() => busy = false);
                              }
                            },
                    ),
                  if (status.loaded)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.stop),
                      label: const Text('Unload'),
                      onPressed: busy
                          ? null
                          : () async {
                              update(() { busy = true; error = null; });
                              status = await _localModel.unloadModel();
                              update(() => busy = false);
                            },
                    ),
                  if (saved != null)
                    TextButton.icon(
                      icon: const Icon(Icons.delete_outline, color: AlphaTheme.coral),
                      label: const Text('Remove', style: TextStyle(color: AlphaTheme.coral)),
                      onPressed: busy
                          ? null
                          : () async {
                              update(() { busy = true; error = null; });
                              await _localModel.unloadModel();
                              await LocalModelStore.clearSaved(deleteFile: true);
                              status = await _localModel.refreshStatus();
                              saved = null;
                              if (mounted) setState(() => _savedModel = null);
                              update(() => busy = false);
                            },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _send(String q) async {
    final trimmed = q.trim();
    if (trimmed.isEmpty || thinking) return;
    ctrl.clear();

    final learned = ref.read(learnedMappingsProvider).value ?? {};
    final snap = ref.read(householdSnapshotProvider);
    final allBreakdowns = ref.read(receiptBreakdownsProvider).value ?? const {};
    final visibleIds = snap.entries.map((e) => e.id).toSet();
    final visibleBreakdowns = {
      for (final e in allBreakdowns.entries)
        if (visibleIds.contains(e.key)) e.key: e.value,
    };
    final budgets = [
      for (final b in snap.budgetProgress)
        (category: b.budget.category, period: b.budget.period, limit: b.limit, spent: b.spent),
    ];
    final goals = <({String name, Money saved, Money target})>[
      for (final g in ref.read(goalsProvider).value ?? const [])
        if (snap.viewerIdentityByWorkspace.containsKey(g.workspaceId))
          (name: g.name as String, saved: Money(g.savedPaise as int), target: Money(g.targetPaise as int)),
    ];
    final unpaidBills = <({String name, DateTime due, Money amount})>[
      for (final bill in ref.read(billsProvider).value ?? const [])
        if (!bill.isPaid && snap.viewerIdentityByWorkspace.containsKey(bill.workspaceId))
          (name: bill.name as String, due: DateTime.fromMillisecondsSinceEpoch(bill.dueDateMillis as int),
              amount: Money(bill.amountPaise as int)),
    ];

    setState(() { thinking = true; });
    await _appendMessage(true, trimmed);

    // Step 1 pipeline: LocalToolModel -> strict Rust validator -> Rust executor.
    final routed = await _router.route(
      query: trimmed,
      workspaceName: snap.workspaceName,
      accounts: snap.accounts,
      aggregateEntries: snap.aggregateEntries,
      visibleEntries: snap.entries,
      visibleBreakdowns: visibleBreakdowns,
      budgets: budgets,
      goals: goals,
      unpaidBills: unpaidBills,
      learned: learned,
    );
    if (routed.handled) {
      if (routed.requiresConfirmation && routed.pendingTask != null) {
        final task = routed.pendingTask!;
        final accNote = task.transaction != null
            ? () {
                final acc = _resolvePaymentAccount(snap, task.transaction!);
                return acc == null ? '' : '\nAccount: ${acc.name}';
              }()
            : '';
        if (mounted) {
          setState(() {
            pendingTask = task;
            thinking = false;
          });
          await _appendMessage(false, 'Got it! Ready to save — please confirm:\n${task.summaryLine}$accNote');
        }
        return;
      }
      if (mounted) {
        await _appendMessage(false, routed.message ?? 'Done.');
        if (mounted) setState(() => thinking = false);
      }
      return;
    }

    final sec = ref.read(securityProvider);
    final requestsGemini = trimmed.toLowerCase().startsWith('ask gemini:');
    final consent = requestsGemini && await sec.isCloudAiConsentEnabled();
    final gemKey = consent ? await sec.getGeminiApiKey() : null;
    final ans = await AiIntelligenceService.askAssistant(
      query: trimmed,
      workspaceName: snap.workspaceName,
      accounts: snap.accounts,
      entries: snap.aggregateEntries,
      summary: snap.summary,
      report: snap.aiReport,
      memberNames: snap.memberNames,
      investmentTotal: snap.investmentCurrentTotal,
      visibleTransactions: snap.entries,
      receiptBreakdowns: visibleBreakdowns,
      budgets: budgets,
      goals: goals,
      unpaidBills: unpaidBills,
      geminiApiKey: gemKey,
      cloudAiConsent: consent,
    );
    if (mounted) {
      await _appendMessage(false, ans);
      if (mounted) {
        setState(() => thinking = false);
      }
    }
  }

  Future<void> _confirmTask(AssistantTaskDraft task) async {
    if (thinking) return;
    final snapshot = ref.read(householdSnapshotProvider);
    final repository = ref.read(repositoryProvider);

    if (task.taskKind == AssistantTaskKind.setBudget) {
      setState(() => thinking = true);
      try {
        await repository.addBudget(
          snapshot.workspaceId,
          task.category!,
          task.period ?? 'MONTHLY',
          task.amount!,
        );
        if (mounted) {
          setState(() => pendingTask = null);
          await _appendMessage(false, 'Saved: ${task.summaryLine}');
        }
      } catch (_) {
        if (mounted) {
          await _appendMessage(false, 'Could not save this budget. Please try again.');
        }
      } finally {
        if (mounted) setState(() => thinking = false);
      }
      return;
    }

    if (task.taskKind == AssistantTaskKind.addGoal) {
      setState(() => thinking = true);
      try {
        await repository.addGoal(
          snapshot.workspaceId,
          task.name!,
          task.amount!,
          Money.zero,
        );
        if (mounted) {
          setState(() => pendingTask = null);
          await _appendMessage(false, 'Saved: ${task.summaryLine}');
        }
      } catch (_) {
        if (mounted) {
          await _appendMessage(false, 'Could not save this savings goal. Please try again.');
        }
      } finally {
        if (mounted) setState(() => thinking = false);
      }
      return;
    }

    if (task.taskKind == AssistantTaskKind.addBill) {
      setState(() => thinking = true);
      try {
        final lower = (task.name ?? '').toLowerCase();
        final cat = lower.contains('electric') || lower.contains('power')
            ? BillCategory.electricity
            : lower.contains('rent')
                ? BillCategory.rent
                : lower.contains('internet') || lower.contains('wifi') || lower.contains('mobile')
                    ? BillCategory.internetMobile
                    : lower.contains('water') || lower.contains('gas')
                        ? BillCategory.waterGas
                        : lower.contains('emi')
                            ? BillCategory.emi
                            : lower.contains('insurance')
                                ? BillCategory.insurance
                                : BillCategory.subscription;
        await repository.addBill(
          snapshot.workspaceId,
          task.name!,
          cat,
          task.amount!,
          task.period ?? 'MONTHLY',
          task.name!,
        );
        if (mounted) {
          setState(() => pendingTask = null);
          await _appendMessage(false, 'Saved: ${task.summaryLine}');
        }
      } catch (_) {
        if (mounted) {
          await _appendMessage(false, 'Could not save this bill. Please try again.');
        }
      } finally {
        if (mounted) setState(() => thinking = false);
      }
      return;
    }

    final draft = task.transaction!;
    final accounts = snapshot.accounts.where((account) =>
        account.workspaceId == snapshot.workspaceId);
    final cash = accounts.where((account) => account.isDefaultCash).firstOrNull ??
        accounts.where((account) => account.type == AccountType.cashInHand).firstOrNull;
    final bank = accounts.where((account) =>
        account.type == AccountType.bankSavings || account.type == AccountType.bankCurrent).firstOrNull;
    final card = accounts.where((account) => account.type == AccountType.creditCard).firstOrNull;
    final paymentAccount = _resolvePaymentAccount(snapshot, draft);
    final (from, to) = switch (draft.kind) {
      TransactionKind.cashWithdrawal => (bank, cash),
      TransactionKind.cashDeposit => (cash, bank),
      TransactionKind.creditCardPayment => (bank, card),
      _ => (null, null),
    };
    final isTransfer = const {
      TransactionKind.cashWithdrawal,
      TransactionKind.cashDeposit,
      TransactionKind.creditCardPayment,
    }.contains(draft.kind);
    if ((isTransfer && (from == null || to == null)) ||
        (!isTransfer && paymentAccount == null)) {
      setState(() => messages.add((false, 'This workspace needs the matching payment accounts. '
          'Add the accounts or use Quick Add to select them.')));
      return;
    }

    setState(() => thinking = true);
    final timestamp = draft.date.millisecondsSinceEpoch;
    final memberId = snapshot.viewerMemberId.isEmpty ? null : snapshot.viewerMemberId;
    try {
      if (isTransfer) {
        await repository.addTransfer(
          workspaceId: snapshot.workspaceId,
          amount: draft.amount,
          fromAccountId: from!.id,
          toAccountId: to!.id,
          kind: draft.kind,
          title: draft.merchant,
          method: draft.paymentMethod,
          timestampMillis: timestamp,
          memberId: memberId,
        );
      } else if (draft.kind == TransactionKind.income) {
        await repository.addIncome(
          workspaceId: snapshot.workspaceId,
          amount: draft.amount,
          toAccountId: paymentAccount!.id,
          category: draft.category,
          source: draft.merchant,
          method: draft.paymentMethod,
          timestampMillis: timestamp,
          memberId: memberId,
        );
      } else {
        await repository.addExpense(
          workspaceId: snapshot.workspaceId,
          amount: draft.amount,
          fromAccountId: paymentAccount!.id,
          category: draft.category,
          merchant: draft.merchant,
          method: draft.paymentMethod,
          timestampMillis: timestamp,
          memberId: memberId,
        );
      }
      if (mounted) {
        setState(() => pendingTask = null);
        await _appendMessage(false, 'Saved to ${paymentAccount?.name ?? "ledger"}: ${draft.summaryLine}');
      }
    } catch (_) {
      if (mounted) {
        await _appendMessage(false, 'Could not save this draft. Check the selected workspace and try again.');
      }
    } finally {
      if (mounted) setState(() => thinking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const prompts = [
      'snacks today 120 from gpay',
      'last time milk price',
      'my budgets',
      'unpaid bills',
      'Compare my expenses with last month',
      'recent transactions',
    ];
    final snap = ref.watch(householdSnapshotProvider);
    final currentScope = '${ref.watch(alphaSyncProvider).currentUser?.id ?? 'offline'}/${snap.workspaceId}';
    if (!_loadingHistory && _historyScope != currentScope) {
      _loadingHistory = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadHistory();
      });
    }
    final activeTx = pendingTask?.transaction;
    final resolvedAcc = activeTx == null ? null : _resolvePaymentAccount(snap, activeTx);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alpha AI Assistant'),
        actions: [
          IconButton(
            tooltip: _localModel.status().loaded
                ? 'Local AI model loaded (${_savedModel?.displayName ?? "GGUF"})'
                : 'Local AI model (llama.cpp)',
            icon: Icon(
              Icons.memory_rounded,
              color: _localModel.status().loaded ? AlphaTheme.incomeTeal : null,
            ),
            onPressed: _showLocalModelSheet,
          ),
          IconButton(
            tooltip: 'Clear chat history',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: messages.length <= 1 ? null : _clearHistory,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(14),
              itemCount: messages.length,
              itemBuilder: (_, i) {
                final (isUser, text) = messages[i];
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(maxWidth: 310),
                    decoration: BoxDecoration(
                      color: isUser ? AlphaTheme.emerald : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(text, style: TextStyle(color: isUser ? Colors.white : null)),
                  ),
                );
              },
            ),
          ),
          if (pendingTask != null)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pendingTask!.title, style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimaryContainer)),
                    Text(pendingTask!.summaryLine, style: const TextStyle(fontSize: 13)),
                    if (resolvedAcc != null)
                      Text('Account: ${resolvedAcc.name}', style: const TextStyle(fontSize: 12)),
                    if (activeTx != null && activeTx.kind == TransactionKind.expense) ...[
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final cat in StandardCategories.expense.take(8))
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(cat, style: const TextStyle(fontSize: 11)),
                                  selected: activeTx.category == cat,
                                  onSelected: (_) => setState(() {
                                    pendingTask = AssistantTaskDraft.transaction(
                                      activeTx.copyWith(category: cat),
                                    );
                                  }),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(children: [
                      FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Confirm & Save'),
                        onPressed: thinking ? null : () => _confirmTask(pendingTask!),
                      ),
                      const SizedBox(width: 8),
                      TextButton(onPressed: () => setState(() => pendingTask = null), child: const Text('Discard')),
                    ]),
                  ],
                ),
              ),
            ),
          if (thinking) const LinearProgressIndicator(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(children: [for (final p in prompts) Padding(padding: const EdgeInsets.only(right: 6), child: ActionChip(label: Text(p), onPressed: () => _send(p)))]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(child: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Log expense, set budget, or ask anything...', border: OutlineInputBorder(), isDense: true), onSubmitted: _send)),
              IconButton(
                tooltip: listening ? 'Listening on this device' : 'Dictate a draft on this device',
                onPressed: thinking || listening ? null : _dictate,
                icon: Icon(listening ? Icons.mic : Icons.mic_none),
              ),
              const SizedBox(width: 8),
              IconButton.filled(icon: const Icon(Icons.send), onPressed: () => _send(ctrl.text)),
            ]),
          ),
        ],
      ),
    );
  }
}
