import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/sensitive_data_guard.dart';
import '../../core/supabase_config.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

/// Modern Welcome, Login, Sign-Up, Password Reset & Offline-First Entry Screen.
/// Every action is real: Supabase Auth (Sign In / Sign Up / Reset Password)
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
  bool _googleBusy = false;
  bool _finalizingOAuth = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _ensureSupabaseReady() async {
    final supa = ref.read(supabaseProvider);
    if (!supa.isReady) {
      final sec = ref.read(securityProvider);
      final (savedUrl, savedKey) = await sec.getSupabaseConfig();
      final ok = await supa.initialize(
        savedUrl?.isNotEmpty == true ? savedUrl : SupabaseConfig.url,
        savedKey?.isNotEmpty == true ? savedKey : SupabaseConfig.publishableKey,
      );
      if (!ok) {
        throw StateError('Unable to reach cloud service. Check your internet or continue offline.');
      }
    }
    if (mounted && !ref.read(supabaseReadyProvider)) {
      ref.read(supabaseReadyProvider.notifier).set(true);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await _ensureSupabaseReady();
      final supa = ref.read(supabaseProvider);
      final email = _emailCtrl.text.trim();
      final pass = _passCtrl.text;

      if (_isSignUp) {
        final res = await supa.signUp(email, pass);
        if (res?.session == null) {
          if (mounted) {
            setState(() {
              _info = 'Account created! Check $email to confirm, then sign in.';
              _isSignUp = false;
              _busy = false;
            });
          }
          return;
        }
      } else {
        final res = await supa.signIn(email, pass);
        if (res?.session == null) {
          throw StateError('Sign in did not return a session. Please try again.');
        }
      }

      // Persist auth choice and pull existing family workspaces in background (non-blocking if empty)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('af_auth_choice_done', true);
      try {
        await supa.syncWithRetry(ref.read(databaseProvider), maxAttempts: 2);
      } catch (_) {
        // Offline-first safe: local onboarding still proceeds cleanly
      }
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      if (mounted) {
        setState(() => _error = _friendlyAuthError(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleBusy = true;
      _error = null;
      _info = null;
    });
    try {
      await _ensureSupabaseReady();
      final launched = await ref.read(supabaseProvider).signInWithGoogle();
      if (!launched && mounted) {
        setState(() => _error = 'Could not open Google sign-in. Please try again or use email.');
      } else if (mounted) {
        setState(() => _info = 'Complete sign-in in your browser to return to Alpha Finance.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = _friendlyAuthError(e));
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    final resetCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter your registered email and we will send a secure reset link.', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: resetCtrl,
              keyboardType: TextInputType.emailAddress,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final email = resetCtrl.text.trim();
              if (!email.contains('@')) return;
              try {
                await _ensureSupabaseReady();
                await ref.read(supabaseProvider).sendPasswordReset(email);
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(_friendlyAuthError(e))),
                  );
                }
              }
            },
            child: const Text('Send Link'),
          ),
        ],
      ),
    );
    resetCtrl.dispose();
    if (sent == true && mounted) {
      setState(() => _info = 'Password reset link sent. Check your inbox.');
    }
  }

  Future<void> _continueOffline() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('af_auth_choice_done', true);
    if (mounted) widget.onContinueOffline();
  }

  String _friendlyAuthError(Object e) {
    final raw = SensitiveDataGuard.redact(e.toString()).toLowerCase();
    if (raw.contains('invalid login credentials') || raw.contains('invalid_credentials')) {
      return 'Incorrect email or password. Please check and try again.';
    }
    if (raw.contains('email not confirmed')) {
      return 'Please confirm your email address before signing in.';
    }
    if (raw.contains('already registered') || raw.contains('user already exists')) {
      return 'An account with this email already exists. Try signing in instead.';
    }
    if (raw.contains('unsupported provider') || raw.contains('provider is not enabled')) {
      return 'Google Sign-In is not enabled in Supabase Auth yet. Enable it in Dashboard → Authentication → Providers → Google.';
    }
    if (raw.contains('rate limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (raw.contains('socketexception') || raw.contains('failed host lookup') || raw.contains('network')) {
      return 'No internet connection. You can continue offline anytime.';
    }
    if (raw.contains('password')) {
      return 'Password must be at least 6 characters.';
    }
    return 'Unable to complete request. Check your details or continue offline.';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final anyBusy = _busy || _googleBusy;

    // Automatically finalize onboarding transition when OAuth deep link completes
    ref.listen<AsyncValue<String?>>(authSessionChangesProvider, (prev, next) async {
      final userId = next.value ?? ref.read(supabaseProvider).currentUser?.id;
      if (userId != null && !_finalizingOAuth) {
        _finalizingOAuth = true;
        if (mounted) {
          setState(() {
            _googleBusy = true;
            _error = null;
            _info = 'Signed in with Google! Setting up your workspace…';
          });
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('af_auth_choice_done', true);
        try {
          await ref.read(supabaseProvider).syncWithRetry(ref.read(databaseProvider), maxAttempts: 2);
        } catch (_) {
          // Offline-first safe
        }
        if (mounted) widget.onAuthenticated();
      }
    });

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
                            hintText: _isSignUp ? 'Minimum 6 characters' : 'Enter your password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePass ? 'Show password' : 'Hide password',
                              icon: Icon(_obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          validator: (v) {
                            if ((v ?? '').length < 6) {
                              return 'Password must be at least 6 characters';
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
                        OutlinedButton(
                          onPressed: anyBusy ? null : _signInWithGoogle,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isDark ? AlphaTheme.darkSurfaceElevated : Colors.white,
                            foregroundColor: isDark ? Colors.white : const Color(0xFF1F1F1F),
                            side: BorderSide(
                              color: isDark ? const Color(0xFF3A4945) : const Color(0xFFDADCE0),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          child: _googleBusy
                              ? const SizedBox(
                                  width: 19,
                                  height: 19,
                                  child: CircularProgressIndicator(strokeWidth: 2.2),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _GoogleGIcon(size: 18),
                                    SizedBox(width: 10),
                                    Text(
                                      'Continue with Google',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                                    ),
                                  ],
                                ),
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

/// Crisp vector-rendered 4-color Google "G" emblem (zero network/asset dependency).
class _GoogleGIcon extends StatelessWidget {
  final double size;
  const _GoogleGIcon({this.size = 18});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _GoogleGPainter(),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final stroke = w * 0.21;
    final rect = Rect.fromCircle(center: center, radius: (w - stroke) / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, paint);
    // Yellow left arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.38, false, paint);
    // Green bottom arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.63, false, paint);
    // Blue right arc
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.1, 0.85, false, paint);

    // Blue horizontal crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTRB(w * 0.50, h * 0.405, w * 0.98, h * 0.605),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
