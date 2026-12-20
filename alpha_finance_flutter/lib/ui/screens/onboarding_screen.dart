import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/money.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

/// Clean 2-step progressive household setup wizard.
/// Step 1: Identity & Opening Balances (with quick presets)
/// Step 2: Household Workspace & Privacy Setup
class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final nameCtrl = TextEditingController();
  final cashCtrl = TextEditingController();
  final bankNameCtrl = TextEditingController(text: 'HDFC Savings');
  final bankBalCtrl = TextEditingController();
  int step = 0;
  bool createFamily = true;
  bool loadSample = false;
  bool saving = false;

  @override
  void dispose() {
    nameCtrl.dispose();
    cashCtrl.dispose();
    bankNameCtrl.dispose();
    bankBalCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    setState(() => saving = true);
    await ref.read(repositoryProvider).initializeHousehold(
          ownerName: nameCtrl.text.trim(),
          openingCash: Money.parseOrNull(cashCtrl.text)?.abs() ?? Money.zero,
          bankName: bankNameCtrl.text.trim(),
          openingBank: Money.parseOrNull(bankBalCtrl.text)?.abs() ?? Money.zero,
          createFamily: createFamily,
          loadSample: loadSample,
        );
    ref.read(unlockedProvider.notifier).set(true);
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 54, 22, 26),
            decoration: const BoxDecoration(gradient: AlphaTheme.heroGradient),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset('assets/brand/alpha_finance_logo_1024.png', width: 42, height: 42),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Step ${step + 1} of 2',
                          style: const TextStyle(color: AlphaTheme.goldSoft, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (step + 1) / 2,
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      color: AlphaTheme.goldSoft,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    step == 0 ? 'Set up your personal ledger' : 'Add family & privacy options',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    step == 0
                        ? 'Enter opening balances for exact double-entry tracking from day one.'
                        : 'Personal items stay private even inside a shared household workspace.',
                    style: const TextStyle(color: Color(0xFFB7D6CF), fontSize: 13.5, height: 1.35),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 22, 20, bottomInset + 24),
              child: step == 0 ? _buildStepOne(scheme) : _buildStepTwo(scheme),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  if (step == 1) ...[
                    OutlinedButton(
                      onPressed: saving ? null : () => setState(() => step = 0),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () {
                              if (step == 0) {
                                setState(() => step = 1);
                              } else {
                                _finish();
                              }
                            },
                      child: Text(
                        saving
                            ? 'Setting up ledger...'
                            : (step == 0 ? 'Continue' : 'Launch Alpha Finance'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepOne(ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Your Name',
            hintText: 'e.g., Arjun',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: bankNameCtrl,
          decoration: const InputDecoration(
            labelText: 'Primary Bank Account',
            hintText: 'e.g., HDFC Savings, SBI, ICICI',
            prefixIcon: Icon(Icons.account_balance_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: bankBalCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Opening Bank Balance (₹, optional)',
            prefixText: '₹ ',
            prefixIcon: Icon(Icons.savings_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: cashCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Opening Cash in Hand (₹)',
            prefixText: '₹ ',
            prefixIcon: Icon(Icons.payments_outlined),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final preset in ['0', '2000', '5000', '10000'])
              ActionChip(
                label: Text('₹$preset'),
                onPressed: () => setState(() => cashCtrl.text = preset),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepTwo(ColorScheme scheme) {
    return Column(
      children: [
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.family_restroom_rounded, color: AlphaTheme.emerald),
            title: const Text('Create Family Household Workspace', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Shared bills, Splitwise settlements, member roles & consolidated reports'),
            value: createFamily,
            onChanged: (v) => setState(() => createFamily = v),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.auto_awesome_outlined, color: AlphaTheme.gold),
            title: const Text('Load Optional Sample Data', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Explore realistic Indian household transactions, budgets & SIPs right away'),
            value: loadSample,
            onChanged: (v) => setState(() {
              loadSample = v;
              if (v) createFamily = true;
            }),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.lock_outline, color: AlphaTheme.emerald, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'You can enable Biometric / PIN Lock, Encrypted Backups, and Supabase Cloud Sync anytime in Hub.',
                  style: TextStyle(fontSize: 12.5, color: scheme.onPrimaryContainer, height: 1.3),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
