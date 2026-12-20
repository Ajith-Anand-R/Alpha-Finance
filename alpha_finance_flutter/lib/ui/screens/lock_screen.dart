import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

class SecurityLockScreen extends ConsumerStatefulWidget {
  final bool biometricEnabled;
  final bool pinEnabled;
  final VoidCallback onUnlocked;

  const SecurityLockScreen({
    super.key,
    required this.biometricEnabled,
    required this.pinEnabled,
    required this.onUnlocked,
  });

  @override
  ConsumerState<SecurityLockScreen> createState() => _SecurityLockScreenState();
}

class _SecurityLockScreenState extends ConsumerState<SecurityLockScreen> {
  String _pin = '';
  String? _error;
  int _lockoutSecs = 0;

  @override
  void initState() {
    super.initState();
    _refreshLockout();
    if (widget.biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
    }
  }

  Future<void> _refreshLockout() async {
    final rem = await ref.read(securityProvider).getLockoutRemainingSeconds();
    if (mounted) setState(() => _lockoutSecs = rem);
  }

  Future<void> _tryBiometric() async {
    final ok = await ref.read(securityProvider).authenticateBiometric();
    if (ok && mounted) widget.onUnlocked();
  }

  Future<void> _onDigit(String d) async {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length == 4) {
      final candidate = _pin;
      final ok = await ref.read(securityProvider).verifyPin(candidate);
      if (ok && mounted) {
        widget.onUnlocked();
      } else {
        await _refreshLockout();
        if (mounted) {
          setState(() {
            _pin = '';
            _error = _lockoutSecs > 0 ? 'Too many attempts. Retry in ${_lockoutSecs}s.' : 'Incorrect PIN';
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AlphaTheme.authGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AlphaTheme.goldSoft.withValues(alpha: 0.45), width: 2),
                  ),
                  child: ClipOval(
                    child: Image.asset('assets/brand/alpha_finance_logo_1024.png', width: 64, height: 64),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Alpha Finance Locked',
                  style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Verify your identity to access household finances',
                  style: TextStyle(color: Color(0xFFB7D6CF), fontSize: 13.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                if (widget.pinEnabled) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 4; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          width: i < _pin.length ? 16 : 14,
                          height: i < _pin.length ? 16 : 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length ? AlphaTheme.goldSoft : Colors.white.withValues(alpha: 0.22),
                            border: Border.all(
                              color: i < _pin.length ? AlphaTheme.goldSoft : Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 22,
                    child: _error != null
                        ? Text(
                            _error!,
                            style: const TextStyle(color: Color(0xFFFF8C97), fontSize: 13, fontWeight: FontWeight.w600),
                          )
                        : null,
                  ),
                  const SizedBox(height: 14),
                  for (final row in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['BIO', '0', 'DEL'],
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final key in row)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: SizedBox(
                                width: 72,
                                height: 72,
                                child: key == 'BIO'
                                    ? (widget.biometricEnabled
                                        ? _KeypadIconBtn(icon: Icons.fingerprint_rounded, onTap: _tryBiometric, accent: AlphaTheme.goldSoft)
                                        : const SizedBox.shrink())
                                    : key == 'DEL'
                                        ? _KeypadIconBtn(
                                            icon: Icons.backspace_outlined,
                                            onTap: () {
                                              if (_pin.isNotEmpty) {
                                                setState(() => _pin = _pin.substring(0, _pin.length - 1));
                                              }
                                            },
                                          )
                                        : Material(
                                            color: Colors.white.withValues(alpha: 0.11),
                                            shape: const CircleBorder(),
                                            child: InkWell(
                                              customBorder: const CircleBorder(),
                                              onTap: () => _onDigit(key),
                                              child: Center(
                                                child: Text(
                                                  key,
                                                  style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w600),
                                                ),
                                              ),
                                            ),
                                          ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ] else if (widget.biometricEnabled) ...[
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AlphaTheme.goldSoft,
                      foregroundColor: AlphaTheme.emeraldDeep,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                    ),
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: const Text('Unlock with Biometrics'),
                    onPressed: _tryBiometric,
                  ),
                ],
                const Spacer(),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shield_outlined, size: 14, color: Color(0xFF9AC5BC)),
                    SizedBox(width: 6),
                    Text('Protected by FLAG_SECURE & PBKDF2 Lockout', style: TextStyle(color: Color(0xFF9AC5BC), fontSize: 11.5)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KeypadIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color accent;
  const _KeypadIconBtn({required this.icon, required this.onTap, this.accent = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Center(child: Icon(icon, color: accent, size: 26)),
      ),
    );
  }
}
