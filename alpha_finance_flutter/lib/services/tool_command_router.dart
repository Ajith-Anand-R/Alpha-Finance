import 'dart:convert';
import '../core/domain.dart';
import '../core/double_entry_engine.dart';
import '../core/money.dart';
import '../core/nl_tx_parser.dart';
import '../data/repositories/bill_breakdown_repository.dart';
import '../domain/models/bill_models.dart';
import 'rust_engine_service.dart';

/// Runtime status of the pluggable local tool-calling model.
class LocalToolModelStatus {
  final bool loaded;
  final String runtime; // "none" | "llama.cpp" | "candle" | "mistral.rs"
  final String? modelId;
  final int contextTokens;
  final bool supportsMmap;
  final String note;

  const LocalToolModelStatus({
    required this.loaded,
    required this.runtime,
    this.modelId,
    this.contextTokens = 0,
    this.supportsMmap = true,
    this.note = '',
  });

  factory LocalToolModelStatus.fromJson(Map<String, dynamic> j) =>
      LocalToolModelStatus(
        loaded: j['loaded'] == true,
        runtime: (j['runtime'] as String?) ?? 'none',
        modelId: j['modelId'] as String?,
        contextTokens: (j['contextTokens'] as num?)?.toInt() ?? 0,
        supportsMmap: j['supportsMmap'] != false,
        note: (j['note'] as String?) ?? '',
      );
}

/// Replaceable interface for local GGUF tool-calling models.
/// - Step 2 plugs in `LlamaCppToolModel` (FunctionGemma 270M Q4 GGUF via llama.cpp).
/// - Later, `CandleToolModel` or `MistralRsToolModel` can replace it without
///   changing Flutter widgets or the Rust command schema/executor.
abstract interface class LocalToolModel {
  String get name;
  LocalToolModelStatus status();

  /// Proposes raw JSON matching the Rust `FinanceCommand` schema.
  /// Returning `null` falls back to the deterministic parser.
  Future<String?> proposeCommand(String prompt, String toolSchemasJson);
}

/// Default unloaded model stub used until a GGUF model runtime is attached in Step 2.
class UnloadedToolModel implements LocalToolModel {
  const UnloadedToolModel();

  @override
  String get name => 'none';

  @override
  LocalToolModelStatus status() => const LocalToolModelStatus(
        loaded: false,
        runtime: 'none',
        modelId: null,
        contextTokens: 0,
        supportsMmap: true,
        note: 'Deterministic fallback active. Ready for llama.cpp FunctionGemma 270M GGUF.',
      );

  @override
  Future<String?> proposeCommand(String prompt, String toolSchemasJson) async => null;
}

/// Result of routing a user message through `LocalToolModel` -> validator -> Rust executor.
class CommandRouteResult {
  final bool handled;
  final bool requiresConfirmation;
  final String? action;
  final String? message;
  final AssistantTaskDraft? pendingTask;
  final String source; // "local_model" | "deterministic_rust" | "deterministic_dart" | "none"

  const CommandRouteResult({
    required this.handled,
    this.requiresConfirmation = false,
    this.action,
    this.message,
    this.pendingTask,
    required this.source,
  });

  static const unhandled = CommandRouteResult(handled: false, source: 'none');
}

/// Orchestrates:
///   LocalToolModel (Step 2: llama.cpp / later Candle or mistral.rs)
///     ↓ (fallback when unloaded or invalid output)
///   Deterministic Parser
///     ↓
///   Strict Rust JSON Validator (`validate_command`)
///     ↓
///   Rust Command Executor (`execute_command`)
///     ↓
///   Read -> immediate result | Write -> confirmation draft (NEVER auto-writes SQLite)
class ToolCommandRouter {
  final LocalToolModel model;
  final RustEngineService? _engineOverride;

  ToolCommandRouter({
    this.model = const UnloadedToolModel(),
    RustEngineService? engine,
  }) : _engineOverride = engine;

  RustEngineService? get _engine => _engineOverride ?? RustEngineService.tryLoad();

  LocalToolModelStatus getModelStatus() {
    final engine = _engine;
    if (model.name == 'none' && engine != null) {
      try {
        final raw = engine.call('local_tool_model_status', {});
        if (raw is Map<String, dynamic>) {
          return LocalToolModelStatus.fromJson(raw);
        }
      } catch (_) {}
    }
    return model.status();
  }

  /// Converts a user prompt into a candidate `FinanceCommand` JSON using the
  /// deterministic fallback parser when the local GGUF model is unloaded.
  static Map<String, dynamic>? deterministicCommandJson(
    String query, {
    DateTime? referenceDate,
    Map<String, String> learned = const {},
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();

    // 1. Write tasks / shorthand entries via deterministic parser.
    final task = NaturalLanguageTxParser.parseTaskOrNull(
      trimmed,
      referenceDate: referenceDate,
      learned: learned,
    );
    if (task != null) {
      return _taskDraftToCommandJson(task);
    }

    // 2. High-confidence read commands executed in Rust integer-paise math.
    if (RegExp(r'\b(my\s+)?budgets?\b').hasMatch(lower) &&
        !lower.contains('shortage')) {
      return {'action': 'list_budgets'};
    }
    if (RegExp(r'\b(my\s+)?goals?\b').hasMatch(lower)) {
      return {'action': 'list_goals'};
    }
    if (RegExp(r'\b(unpaid|upcoming|pending|due)\s+bills?\b|\bmy\s+bills?\b').hasMatch(lower)) {
      return {'action': 'list_unpaid_bills'};
    }
    if (RegExp(r'\b(recent|latest|last\s+\d+)\s+(transactions?|expenses?|entries?)\b').hasMatch(lower)) {
      final limMatch = RegExp(r'\blast\s+(\d+)\b').firstMatch(lower);
      final lim = int.tryParse(limMatch?.group(1) ?? '');
      return {
        'action': 'recent_transactions',
        if (lim != null && lim >= 1 && lim <= 50) 'limit': lim,
      };
    }

    // Simple spending query ("how much did I spend on food this month")
    if (RegExp(r'\b(spend|spent|spending|expenses?)\b').hasMatch(lower) &&
        !lower.contains('compare') &&
        !lower.contains('why') &&
        !lower.contains('who') &&
        !lower.contains('essential') &&
        !lower.contains('discretionary') &&
        !lower.contains('member') &&
        !lower.contains('afford')) {
      final period = lower.contains('today')
          ? 'today'
          : lower.contains('yesterday')
              ? 'yesterday'
              : lower.contains('last 7') || lower.contains('last seven')
                  ? 'last_7_days'
                  : lower.contains('last week')
                      ? 'last_week'
                      : lower.contains('last month') || lower.contains('previous month')
                          ? 'last_month'
                          : lower.contains('last 6') || lower.contains('last six')
                              ? 'last_6_months'
                              : lower.contains('this year') || lower.contains('financial year')
                                  ? 'financial_year'
                                  : 'current_month';
      String? cat;
      if (lower.contains('grocer') || lower.contains('milk') || lower.contains('veg')) {
        cat = 'Groceries';
      } else if (lower.contains('food') || lower.contains('dining') || lower.contains('snack')) {
        cat = 'Food & Dining';
      } else if (lower.contains('fuel') || lower.contains('petrol') || lower.contains('transport')) {
        cat = 'Fuel & Transport';
      } else if (lower.contains('rent')) {
        cat = 'Rent & Housing';
      } else if (lower.contains('util') || lower.contains('bill') || lower.contains('electric')) {
        cat = 'Utilities & Bills';
      } else if (lower.contains('health') || lower.contains('medic')) {
        cat = 'Healthcare';
      } else if (lower.contains('shop')) {
        cat = 'Shopping';
      } else if (lower.contains('travel')) {
        cat = 'Travel';
      } else if (lower.contains('sub')) {
        cat = 'Subscriptions';
      }
      return {
        'action': 'calculate_spending',
        if (cat != null) 'category': cat,
        'period': period,
      };
    }

    return null;
  }

  static Map<String, dynamic> _taskDraftToCommandJson(AssistantTaskDraft task) {
    switch (task.taskKind) {
      case AssistantTaskKind.setBudget:
        return {
          'action': 'set_budget',
          'category': task.category,
          'amount_paise': task.amount!.paise,
          'period': (task.period ?? 'MONTHLY').toLowerCase(),
        };
      case AssistantTaskKind.addGoal:
        return {
          'action': 'add_goal',
          'name': task.name,
          'target_paise': task.amount!.paise,
        };
      case AssistantTaskKind.addBill:
        final freq = switch ((task.period ?? 'MONTHLY').toUpperCase()) {
          'ONE_TIME' => 'one_time',
          'QUARTERLY' => 'quarterly',
          'YEARLY' => 'yearly',
          _ => 'monthly',
        };
        return {
          'action': 'add_bill',
          'name': task.name,
          'amount_paise': task.amount!.paise,
          'frequency': freq,
        };
      case AssistantTaskKind.transaction:
        final tx = task.transaction!;
        final method = switch (tx.paymentMethod) {
          PaymentMethod.cash => 'cash',
          PaymentMethod.creditCard => 'credit_card',
          PaymentMethod.debitCard => 'debit_card',
          PaymentMethod.netBanking => 'net_banking',
          PaymentMethod.neft => 'neft',
          PaymentMethod.imps => 'imps',
          PaymentMethod.autoDebit => 'auto_debit',
          PaymentMethod.wallet => 'wallet',
          PaymentMethod.other => 'other',
          PaymentMethod.upi => 'upi',
        };
        final dateIso =
            '${tx.date.year.toString().padLeft(4, '0')}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}';
        if (tx.kind == TransactionKind.income) {
          return {
            'action': 'record_income',
            'amount_paise': tx.amount.paise,
            'source': tx.merchant,
            'category': tx.category,
            'payment_method': method,
            'date_iso': dateIso,
            if (tx.accountHint != null) 'account_hint': tx.accountHint,
          };
        }
        if (tx.kind == TransactionKind.cashWithdrawal ||
            tx.kind == TransactionKind.cashDeposit ||
            tx.kind == TransactionKind.creditCardPayment) {
          final kind = switch (tx.kind) {
            TransactionKind.cashDeposit => 'cash_deposit',
            TransactionKind.creditCardPayment => 'credit_card_payment',
            _ => 'cash_withdrawal',
          };
          return {
            'action': 'record_transfer',
            'amount_paise': tx.amount.paise,
            'kind': kind,
            'title': tx.merchant,
            'payment_method': method,
            'date_iso': dateIso,
          };
        }
        return {
          'action': 'record_expense',
          'amount_paise': tx.amount.paise,
          'merchant': tx.merchant,
          'category': tx.category,
          'payment_method': method,
          'date_iso': dateIso,
          if (tx.accountHint != null) 'account_hint': tx.accountHint,
        };
    }
  }

  /// Converts a validated command JSON object back into a confirmable UI draft.
  static AssistantTaskDraft? commandToTaskDraft(
    Map<String, dynamic> validated,
    String rawQuery,
  ) {
    final action = validated['action'] as String?;
    DateTime parseDate() {
      final iso = validated['date_iso'] as String?;
      if (iso != null) {
        final d = DateTime.tryParse(iso);
        if (d != null) return d;
      }
      return DateTime.now();
    }

    PaymentMethod parseMethod() => switch (validated['payment_method']) {
          'cash' => PaymentMethod.cash,
          'credit_card' => PaymentMethod.creditCard,
          'debit_card' => PaymentMethod.debitCard,
          'net_banking' => PaymentMethod.netBanking,
          'neft' => PaymentMethod.neft,
          'imps' => PaymentMethod.imps,
          'auto_debit' => PaymentMethod.autoDebit,
          'wallet' => PaymentMethod.wallet,
          'other' => PaymentMethod.other,
          _ => PaymentMethod.upi,
        };

    switch (action) {
      case 'record_expense':
        return AssistantTaskDraft.transaction(NaturalLanguageTxDraft(
          kind: TransactionKind.expense,
          amount: Money((validated['amount_paise'] as num).toInt()),
          merchant: validated['merchant'] as String,
          category: validated['category'] as String,
          paymentMethod: parseMethod(),
          date: parseDate(),
          rawQuery: rawQuery,
          confidence: 0.9,
          accountHint: validated['account_hint'] as String?,
        ));
      case 'record_income':
        return AssistantTaskDraft.transaction(NaturalLanguageTxDraft(
          kind: TransactionKind.income,
          amount: Money((validated['amount_paise'] as num).toInt()),
          merchant: validated['source'] as String,
          category: validated['category'] as String,
          paymentMethod: parseMethod(),
          date: parseDate(),
          rawQuery: rawQuery,
          confidence: 0.9,
          accountHint: validated['account_hint'] as String?,
        ));
      case 'record_transfer':
        final kind = switch (validated['kind']) {
          'cash_deposit' => TransactionKind.cashDeposit,
          'credit_card_payment' => TransactionKind.creditCardPayment,
          _ => TransactionKind.cashWithdrawal,
        };
        return AssistantTaskDraft.transaction(NaturalLanguageTxDraft(
          kind: kind,
          amount: Money((validated['amount_paise'] as num).toInt()),
          merchant: validated['title'] as String,
          category: kind == TransactionKind.cashWithdrawal ? 'ATM Withdrawal' : 'Transfer',
          paymentMethod: parseMethod(),
          date: parseDate(),
          rawQuery: rawQuery,
          confidence: 0.9,
        ));
      case 'set_budget':
        return AssistantTaskDraft.budget(
          rawQuery: rawQuery,
          category: validated['category'] as String,
          amount: Money((validated['amount_paise'] as num).toInt()),
          period: ((validated['period'] as String?) ?? 'monthly').toUpperCase(),
        );
      case 'add_goal':
        return AssistantTaskDraft.goal(
          rawQuery: rawQuery,
          name: validated['name'] as String,
          amount: Money((validated['target_paise'] as num).toInt()),
        );
      case 'add_bill':
        return AssistantTaskDraft.bill(
          rawQuery: rawQuery,
          name: validated['name'] as String,
          amount: Money((validated['amount_paise'] as num).toInt()),
          period: ((validated['frequency'] as String?) ?? 'monthly').toUpperCase(),
        );
      default:
        return null;
    }
  }

  /// Runs the full Step 1 pipeline:
  ///   LocalToolModel -> strict Rust validation -> Rust execution (or confirmation draft).
  Future<CommandRouteResult> route({
    required String query,
    required String workspaceName,
    required List<LedgerAccountModel> accounts,
    required List<JournalEntryModel> aggregateEntries,
    required List<JournalEntryModel> visibleEntries,
    Map<String, BillBreakdown> visibleBreakdowns = const {},
    List<({String category, String period, Money limit, Money spent})> budgets = const [],
    List<({String name, Money saved, Money target})> goals = const [],
    List<({String name, DateTime due, Money amount})> unpaidBills = const [],
    Map<String, String> learned = const {},
    DateTime? referenceDate,
  }) async {
    final now = referenceDate ?? DateTime.now();
    final engine = _engine;
    final refIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    // 1. Try pluggable LocalToolModel (currently UnloadedToolModel -> returns null).
    Map<String, dynamic>? candidate;
    var usedLocalModel = false;
    if (model.status().loaded) {
      final schemasJson = engine != null
          ? jsonEncode(engine.call('list_command_schemas', {}))
          : '{"version":1,"commands":[]}';
      final rawProposal = await model.proposeCommand(query, schemasJson);
      if (rawProposal != null && rawProposal.trim().isNotEmpty) {
        if (engine != null) {
          try {
            final validated = engine.call('validate_command', {'commandJson': rawProposal});
            if (validated is Map<String, dynamic>) {
              candidate = validated;
              usedLocalModel = true;
            }
          } catch (_) {
            // Invalid model output MUST fall back safely to deterministic parser.
          }
        }
      }
    }

    // 2. Deterministic parser fallback.
    candidate ??= deterministicCommandJson(query, referenceDate: now, learned: learned);
    if (candidate == null) {
      return CommandRouteResult.unhandled;
    }

    // 3. Validate & execute via native Rust engine when available.
    if (engine != null) {
      try {
        final validated = engine.call('validate_command', {'commandJson': jsonEncode(candidate)});
        if (validated is! Map<String, dynamic>) {
          return CommandRouteResult.unhandled;
        }
        final receiptItems = <Map<String, dynamic>>[];
        for (final entry in visibleEntries) {
          final raw = visibleBreakdowns[entry.id];
          if (raw == null || entry.isDeleted || entry.importSource == 'summary_only') continue;
          final bill = BillBreakdownRepository.hydrateWithEntry(raw, entry);
          for (final item in bill.items) {
            final up = item.unitPrice ??
                (item.quantity > 0 ? Money((item.amount.paise / item.quantity).round()) : item.amount);
            receiptItems.add({
              'entryId': entry.id,
              'merchant': bill.merchant,
              'timestampMillis': entry.timestampMillis,
              'name': item.name,
              'quantity': item.quantity,
              'unit': item.unit,
              'unitPricePaise': up.paise,
              'lineTotalPaise': item.amount.paise,
            });
          }
        }
        final result = engine.call('execute_command', {
          'command': validated,
          'workspaceName': workspaceName,
          'referenceDateIso': refIso,
          'accounts': accounts.map(_accountJson).toList(),
          'entries': aggregateEntries.map(_entryJson).toList(),
          'receiptItems': receiptItems,
          'budgets': [
            for (final b in budgets)
              {
                'category': b.category,
                'period': b.period,
                'limitPaise': b.limit.paise,
                'spentPaise': b.spent.paise,
              },
          ],
          'goals': [
            for (final g in goals)
              {
                'name': g.name,
                'savedPaise': g.saved.paise,
                'targetPaise': g.target.paise,
              },
          ],
          'bills': [
            for (final b in unpaidBills)
              {
                'name': b.name,
                'amountPaise': b.amount.paise,
                'dueDateIso':
                    '${b.due.year.toString().padLeft(4, '0')}-${b.due.month.toString().padLeft(2, '0')}-${b.due.day.toString().padLeft(2, '0')}',
                'isPaid': false,
              },
          ],
        });
        if (result is Map<String, dynamic>) {
          final needsConfirm = result['requiresConfirmation'] == true;
          final payload = result['data'] is Map
              ? Map<String, dynamic>.from(result['data'] as Map)
              : validated;
          return CommandRouteResult(
            handled: true,
            requiresConfirmation: needsConfirm,
            action: result['action'] as String?,
            message: result['message'] as String?,
            pendingTask: needsConfirm ? commandToTaskDraft(payload, query) : null,
            source: usedLocalModel ? 'local_model' : 'deterministic_rust',
          );
        }
      } catch (_) {
        // If the bundled native .so predates the Step 1 ops, fall through to Dart parity!
      }
    }

    // 4. Safe Dart parity for write commands when the native .so is unavailable/older.
    final draft = commandToTaskDraft(candidate, query);
    if (draft != null) {
      return CommandRouteResult(
        handled: true,
        requiresConfirmation: true,
        action: candidate['action'] as String?,
        message: draft.summaryLine,
        pendingTask: draft,
        source: 'deterministic_dart',
      );
    }
    return CommandRouteResult.unhandled;
  }

  static String _rustAccountType(AccountType t) => switch (t) {
        AccountType.bankSavings => 'BANK_SAVINGS',
        AccountType.bankCurrent => 'BANK_CURRENT',
        AccountType.cashInHand => 'CASH_IN_HAND',
        AccountType.upiWallet => 'UPI_WALLET',
        AccountType.investment => 'INVESTMENT',
        AccountType.fixedDeposit => 'FIXED_DEPOSIT',
        AccountType.epfPpf => 'EPF_PPF',
        AccountType.goldSilver => 'GOLD_SILVER',
        AccountType.receivable => 'RECEIVABLE',
        AccountType.otherAsset => 'OTHER_ASSET',
        AccountType.creditCard => 'CREDIT_CARD',
        AccountType.loan => 'LOAN',
        AccountType.payable => 'PAYABLE',
        AccountType.incomeCategory => 'INCOME_CATEGORY',
        AccountType.expenseCategory => 'EXPENSE_CATEGORY',
        AccountType.openingEquity => 'OPENING_EQUITY',
      };

  static String _rustEntryKind(TransactionKind k) => switch (k) {
        TransactionKind.expense => 'EXPENSE',
        TransactionKind.income => 'INCOME',
        TransactionKind.transfer => 'TRANSFER',
        TransactionKind.cashWithdrawal => 'CASH_WITHDRAWAL',
        TransactionKind.cashDeposit => 'CASH_DEPOSIT',
        TransactionKind.creditCardPayment => 'CREDIT_CARD_PAYMENT',
        TransactionKind.refund => 'REFUND',
        TransactionKind.reversal => 'REVERSAL',
        TransactionKind.openingBalance => 'OPENING_BALANCE',
        TransactionKind.cashAdjustment => 'LOAN_RECEIVED',
        TransactionKind.loanGiven => 'LOAN_GIVEN',
        TransactionKind.borrowed => 'BORROWED',
      };

  static Map<String, dynamic> _accountJson(LedgerAccountModel a) => {
        'id': a.id,
        'workspaceId': a.workspaceId,
        'name': a.name,
        'type': _rustAccountType(a.type),
        'institution': a.institution,
        'lastFourDigits': a.lastFourDigits,
        'creditLimit': a.creditLimit.paise,
        'isDefaultCash': a.isDefaultCash,
        'isActive': true,
      };

  static Map<String, dynamic> _entryJson(JournalEntryModel e) => {
        'id': e.id,
        'workspaceId': e.workspaceId,
        'timestampMillis': e.timestampMillis,
        'kind': _rustEntryKind(e.kind),
        'title': e.title,
        'merchant': e.merchant,
        'paymentMethod': e.paymentMethod.name.toUpperCase(),
        'referenceId': e.referenceId,
        'notes': e.notes,
        'memberId': e.memberId,
        'importSource': e.importSource,
        'isDeleted': e.isDeleted,
        'lines': [
          for (final l in e.lines)
            {
              'id': l.id,
              'entryId': l.entryId,
              'accountId': l.accountId,
              'debit': l.debit.paise,
              'credit': l.credit.paise,
              'category': l.category,
              'memo': l.memo,
              'memberId': l.memberId,
            },
        ],
      };
}
