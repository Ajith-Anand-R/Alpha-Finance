import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../state/app_controller.dart';
import '../../services/alpha_sync_service.dart';
import '../theme.dart';
import '../widgets/cloud_host_login.dart';

/// Modern Welcome, Login, Sign-Up, Password Reset & Offline-First Entry Screen.
/// Alpha Cloud authentication (sign in, sign up and recovery)
/// or Continue Offline (local-only SQLite mode with zero cloud dependency).
class AuthScreen extends ConsumerStatefulWidget {
  final VoidCallback onAuthenticated;
  final VoidCallback onContinueOffline;

  const AuthScreen({
    super.key,
    required this.onAuthenticated,
    required this.onContinueOffline,
  });

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _obscurePass = true;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _error = null; _info = null; });
    try {
      final service = ref.read(alphaSyncProvider);
      await service.initialize();
      final session = _isSignUp
          ? await service.signUp(_emailCtrl.text, _passCtrl.text)
          : await service.signIn(_emailCtrl.text, _passCtrl.text);
      if (session.recoveryCode != null && mounted) {
        await showDialog<void>(context: context, barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Save your recovery code'),
            content: SelectableText('Keep this code somewhere safe. It is shown once.\n\n${session.recoveryCode}'),
            actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('I saved it'))],
          ));
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('af_auth_choice_done', true);
      await service.syncWithRetry(ref.read(databaseProvider), maxAttempts: 1);
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      if (mounted) setState(() => _error = _friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claimMigratedAccount() async {
    final email = TextEditingController(text: _emailCtrl.text);
    final code = TextEditingController();
    final password = TextEditingController();
    AlphaSession? claimed;
    await showDialog<void>(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
      title: const Text('Claim migrated account'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: email, decoration: const InputDecoration(labelText: 'Original email')),
        TextField(controller: code, obscureText: true, decoration: const InputDecoration(labelText: 'Migration claim code')),
        TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'New password (12+ characters)')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () async {
          try {
            final service = ref.read(alphaSyncProvider);
            await service.initialize();
            claimed = await service.claim(email.text, code.text, password.text);
            if (ctx.mounted) Navigator.pop(ctx);
          } catch (_) {
            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Claim failed. Check the code and cloud connection.')));
          }
        }, child: const Text('Claim account')),
      ],
    ));
    email.dispose(); code.dispose(); password.dispose();
    if (claimed == null || !mounted) return;
    await showDialog<void>(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
      title: const Text('Save your recovery code'),
      content: SelectableText('Keep this code somewhere safe. It is shown once.\n\n${claimed!.recoveryCode}'),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('I saved it'))],
    ));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('af_auth_choice_done', true);
    await ref.read(alphaSyncProvider).syncWithRetry(ref.read(databaseProvider), maxAttempts: 1);
    if (mounted) widget.onAuthenticated();
  }

  Future<void> _handleForgotPassword() async {
    final email = TextEditingController(text: _emailCtrl.text);
    final code = TextEditingController();
    final password = TextEditingController();
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Recover Alpha Cloud account'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
        TextField(controller: code, obscureText: true, decoration: const InputDecoration(labelText: 'Recovery code')),
        TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'New password (12+ characters)')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () async {
          try {
            final service = ref.read(alphaSyncProvider);
            await service.initialize();
            await service.recover(email.text, code.text, password.text);
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) setState(() => _info = 'Password reset. Sign in with your new password.');
          } catch (e) {
            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Recovery failed. Check the code and connection.')));
          }
        }, child: const Text('Reset password')),
      ],
    ));
    email.dispose(); code.dispose(); password.dispose();
  }

  String _friendlyAuthError(Object e) {
    final s = e.toString().toLowerCase();
    if (s.contains('invalid login')) return 'Incorrect email or password, or session expired.';
    if (s.contains('conflict')) return 'This account already exists. Try signing in.';
    if (s.contains('too many')) return 'Too many attempts. Try again later.';
    return 'Could not connect to Alpha Cloud. Check the connection and try again.';
  }

  Future<void> _continueOffline() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('af_auth_choice_done', true);
    if (mounted) widget.onContinueOffline();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final anyBusy = _busy;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AlphaTheme.authGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 24, 20, bottomInset + 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand Header
                Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset('assets/brand/alpha_finance_logo_1024.png', width: 54, height: 54),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Alpha Finance',
                            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                          ),
                          Text(
                            'Private Personal & Family Wealth OS',
                            style: TextStyle(color: Color(0xFFB7D6CF), fontSize: 12.5, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Clarity across every\nrupee in your household.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _TrustPill(Icons.verified_user_outlined, 'RLS Family Privacy'),
                    _TrustPill(Icons.document_scanner_outlined, 'On-Device OCR'),
                    _TrustPill(Icons.account_balance_outlined, 'Double-Entry'),
                  ],
                ),
                const SizedBox(height: 24),

                // Main Auth Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AlphaTheme.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 30,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Mode Segmented Switch
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark ? AlphaTheme.darkSurfaceElevated : const Color(0xFFEDF3F1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _ModeTab(
                                  label: 'Sign In',
                                  selected: !_isSignUp,
                                  onTap: () => setState(() {
                                    _isSignUp = false;
                                    _error = null;
                                    _info = null;
                                  }),
                                ),
                              ),
                              Expanded(
                                child: _ModeTab(
                                  label: 'Create Account',
                                  selected: _isSignUp,
                                  onTap: () => setState(() {
                                    _isSignUp = true;
                                    _error = null;
                                    _info = null;
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (_error != null) ...[
                          _FeedbackBanner(text: _error!, isError: true),
                          const SizedBox(height: 12),
                        ],
                        if (_info != null) ...[
                          _FeedbackBanner(text: _info!, isError: false),
                          const SizedBox(height: 12),
                        ],

                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Email Address',
                            hintText: 'you@example.com',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            if (t.isEmpty || !t.contains('@') || !t.contains('.')) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: _obscurePass,
                          textInputAction: _isSignUp ? TextInputAction.next : TextInputAction.done,
                          autofillHints: [_isSignUp ? AutofillHints.newPassword : AutofillHints.password],
                          onFieldSubmitted: (_) {
                            if (!_isSignUp) _submit();
                          },
                          decoration: InputDecoration(
                            labelText: 'Password',
                            hintText: _isSignUp ? 'Minimum 12 characters' : 'Enter your password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePass ? 'Show password' : 'Hide password',
                              icon: Icon(_obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          validator: (v) {
                            if ((v ?? '').length < 12) {
                              return 'Password must be at least 12 characters';
                            }
                            return null;
                          },
                        ),
                        if (_isSignUp) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _confirmCtrl,
                            obscureText: _obscurePass,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                              labelText: 'Confirm Password',
                              prefixIcon: Icon(Icons.lock_reset_outlined),
                            ),
                            validator: (v) {
                              if (v != _passCtrl.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                        ],
                        if (!_isSignUp)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: anyBusy ? null : _handleForgotPassword,
                              child: const Text('Forgot password?', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            ),
                          )
                        else
                          const SizedBox(height: 14),

                        FilledButton(
                          onPressed: anyBusy ? null : _submit,
                          child: _busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2.3, color: Colors.white),
                                )
                              : Text(_isSignUp ? 'Create Account & Sync' : 'Sign In Securely'),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Text('OR', style: Theme.of(context).textTheme.labelSmall),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.cloud_outlined),
                          label: Text(ref.read(alphaSyncProvider).isHostConnected
                              ? 'Alpha Cloud connected'
                              : 'Connect Alpha Cloud host'),
                          onPressed: anyBusy ? null : () async {
                            await showCloudHostLogin(context, ref);
                            if (mounted) setState(() {});
                          },
                        ),
                          TextButton(
                            onPressed: anyBusy ? null : _claimMigratedAccount,
                            child: const Text('Claim migrated account'),
                          ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.offline_bolt_outlined, size: 19),
                          label: const Text('Continue Offline (Local Only)'),
                          onPressed: anyBusy ? null : _continueOffline,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Offline mode keeps 100% of your financial records encrypted on this device with no account required.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            height: 1.3,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'HTTPS-only transport • Zero banking passwords or OTPs ever requested',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF9AC5BC), fontSize: 11.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TrustPill(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AlphaTheme.goldSoft),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? (isDark ? AlphaTheme.darkSurface : Colors.white) : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? (isDark ? AlphaTheme.emeraldBright : AlphaTheme.emeraldDeep)
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  final String text;
  final bool isError;
  const _FeedbackBanner({required this.text, required this.isError});

  @override
  Widget build(BuildContext context) {
    final color = isError ? AlphaTheme.coral : AlphaTheme.incomeTeal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isError ? Icons.error_outline : Icons.check_circle_outline, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
