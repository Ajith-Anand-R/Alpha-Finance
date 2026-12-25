import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_finance/core/domain.dart';
import 'package:alpha_finance/core/double_entry_engine.dart';
import 'package:alpha_finance/core/money.dart';
import 'package:alpha_finance/core/nl_tx_parser.dart';
import 'package:alpha_finance/services/tool_command_router.dart';

class _FakeInvalidToolModel implements LocalToolModel {
  @override
  String get name => 'fake-bad';

  @override
  LocalToolModelStatus status() => const LocalToolModelStatus(
        loaded: true,
        runtime: 'llama.cpp',
        modelId: 'fake-model',
        contextTokens: 1024,
      );

  @override
  Future<String?> proposeCommand(String prompt, String toolSchemasJson) async =>
      '{"action":"record_expense","amount_paise":120.5,"unknown_field":true}';
}

void main() {
  test('UnloadedToolModel stays unloaded and reports deterministic fallback', () async {
    const model = UnloadedToolModel();
    expect(model.name, 'none');
    expect(model.status().loaded, false);
    expect(await model.proposeCommand('snacks 120', '{}'), isNull);
  });

  test('ToolCommandRouter maps natural entries & tasks to strict command JSON', () {
    final now = DateTime(2026, 12, 26);

    final snacks = ToolCommandRouter.deterministicCommandJson(
      'snacks today 120 from gpay',
      referenceDate: now,
    )!;
    expect(snacks['action'], 'record_expense');
    expect(snacks['amount_paise'], 12000);
    expect(snacks['merchant'], 'Snacks');
    expect(snacks['category'], 'Food & Dining');
    expect(snacks['payment_method'], 'upi');
    expect(snacks['account_hint'], 'gpay');
    expect(snacks['date_iso'], '2026-12-26');

    final budget = ToolCommandRouter.deterministicCommandJson(
      'set grocery budget 8000',
      referenceDate: now,
    )!;
    expect(budget['action'], 'set_budget');
    expect(budget['category'], 'Groceries');
    expect(budget['amount_paise'], 800000);
    expect(budget['period'], 'monthly');

    final spending = ToolCommandRouter.deterministicCommandJson(
      'how much did I spend on food this month?',
      referenceDate: now,
    )!;
    expect(spending['action'], 'calculate_spending');
    expect(spending['category'], 'Food & Dining');
    expect(spending['period'], 'current_month');
  });

  test('Invalid LocalToolModel output safely falls back to deterministic parser', () async {
    final router = ToolCommandRouter(model: _FakeInvalidToolModel());
    final result = await router.route(
      query: 'snacks today 120 from gpay',
      workspaceName: 'Personal',
      accounts: const [
        LedgerAccountModel(
          id: 'bank',
          workspaceId: 'ws',
          name: 'Canara Bank',
          type: AccountType.bankSavings,
        ),
      ],
      aggregateEntries: const [],
      visibleEntries: const [],
      referenceDate: DateTime(2026, 12, 26),
    );
    expect(result.handled, true);
    expect(result.requiresConfirmation, true);
    expect(result.pendingTask?.taskKind, AssistantTaskKind.transaction);
    expect(result.pendingTask?.transaction?.amount, const Money(12000));
    expect(result.pendingTask?.transaction?.merchant, 'Snacks');
  });
}
