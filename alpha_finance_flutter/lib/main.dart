import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/sensitive_data_guard.dart';
import 'core/supabase_config.dart';
import 'services/background_service.dart';
import 'state/app_controller.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/household_hub_screen.dart';
import 'ui/screens/import_screen.dart';
import 'ui/screens/insights_screen.dart';
import 'ui/screens/ledger_screen.dart';
import 'ui/screens/lock_screen.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/theme.dart';
import 'ui/labels.dart';
import 'ui/widgets/quick_add_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Privacy-safe global error handlers (never emit raw financial values/PII)
  FlutterError.onError = (details) {
    final safeMsg = SensitiveDataGuard.redact(details.exceptionAsString());
    final firstFrame = details.stack?.toString().split('\n').take(3).join(' | ') ?? '';
    debugPrint('AlphaFinance[UI]: $safeMsg${firstFrame.isNotEmpty ? ' :: ${SensitiveDataGuard.redact(firstFrame)}' : ''}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('AlphaFinance[ASYNC]: ${SensitiveDataGuard.redact(error.toString())}');
    return true;
  };
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await BackgroundService.initialize();
  final prefs = await SharedPreferences.getInstance();
  final savedDark = prefs.getBool('af_dark_mode') ?? false;
  final savedAuthChoice = prefs.getBool('af_auth_choice_done') ?? false;
  runApp(
    ProviderScope(
      child: AlphaFinanceApp(
        initialAmoledMode: prefs.getBool('af_amoled') ?? false,
        initialLanguage: prefs.getString('af_language') == 'ta' ? 'ta' : 'en',
        initialDarkMode: savedDark,
        initialAuthChoiceDone: savedAuthChoice,
      ),
    ),
  );
}

class AlphaFinanceApp extends ConsumerStatefulWidget {
  final bool initialDarkMode;
  final bool initialAuthChoiceDone;
  final bool initialAmoledMode;
  final String initialLanguage;

  const AlphaFinanceApp({
    super.key,
    this.initialDarkMode = false,
    this.initialAuthChoiceDone = false,
    this.initialAmoledMode = false,
    this.initialLanguage = 'en',
  });

  @override
  ConsumerState<AlphaFinanceApp> createState() => _AlphaFinanceAppState();
}

class _AlphaFinanceAppState extends ConsumerState<AlphaFinanceApp> with WidgetsBindingObserver {
  bool _lockChecked = false;
  bool _bioEnabled = false;
  bool _pinEnabled = false;
  DateTime? _pausedAt;
  static const _autoLockTimeout = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSecurityState());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_bioEnabled && !_pinEnabled) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (pausedAt != null && DateTime.now().difference(pausedAt) >= _autoLockTimeout) {
        ref.read(unlockedProvider.notifier).set(false);
      }
    }
  }

  Future<void> _loadSecurityState() async {
    if (!mounted) return;
    ref.read(darkModeProvider.notifier).set(widget.initialDarkMode);
    ref.read(amoledModeProvider.notifier).set(widget.initialAmoledMode);
    ref.read(languageProvider.notifier).set(widget.initialLanguage);
    ref.read(authChoiceDoneProvider.notifier).set(widget.initialAuthChoiceDone);
    final sec = ref.read(securityProvider);
    bool bio = false;
    bool pin = false;
    bool flagSecure = true;
    String? savedUrl;
    String? savedKey;
    try {
      bio = await sec.isBiometricEnabled();
      pin = await sec.isPinEnabled();
      flagSecure = await sec.isFlagSecureEnabled();
      await sec.setFlagSecure(flagSecure);
      final cfg = await sec.getSupabaseConfig();
      savedUrl = cfg.$1;
      savedKey = cfg.$2;
    } catch (_) {
      // Safe fallback if keystore channel is unavailable during startup
    }
    try {
      final ready = await ref.read(supabaseProvider).initialize(
            savedUrl?.isNotEmpty == true ? savedUrl : SupabaseConfig.url,
            savedKey?.isNotEmpty == true ? savedKey : SupabaseConfig.publishableKey,
          );
      if (ready && mounted) {
        ref.read(supabaseReadyProvider.notifier).set(true);
      }
      if (ref.read(supabaseProvider).currentUser != null) {
        ref.read(authChoiceDoneProvider.notifier).set(true);
      }
    } catch (_) {
      // Strictly offline-first safe
    }
    if (!mounted) return;
    if (!bio && !pin) {
      ref.read(unlockedProvider.notifier).set(true);
    }
    setState(() {
      _bioEnabled = bio;
      _pinEnabled = pin;
      _lockChecked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(darkModeProvider);
    final workspacesAsync = ref.watch(workspacesProvider);
    final unlocked = ref.watch(unlockedProvider);
    final authChoiceDone = ref.watch(authChoiceDoneProvider);
    ref.watch(authSessionChangesProvider);
    final hasCloudUser = ref.watch(supabaseProvider).currentUser != null;

    return MaterialApp(
      title: 'Alpha Finance',
      debugShowCheckedModeBanner: false,
      theme: AlphaTheme.light(),
      locale: Locale(ref.watch(languageProvider)),
      supportedLocales: const [Locale('en'), Locale('ta')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      darkTheme: ref.watch(amoledModeProvider) ? AlphaTheme.amoled() : AlphaTheme.dark(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: !_lockChecked
          ? const _SplashScreen()
          : workspacesAsync.when(
              loading: () => const _SplashScreen(),
              error: (e, _) => Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Database init error: ${SensitiveDataGuard.redact(e.toString())}', textAlign: TextAlign.center),
                  ),
                ),
              ),
              data: (workspaces) {
                // Logical entry flow:
                // 1. Existing local workspaces -> Lock (if enabled) -> App Shell
                // 2. Fresh install & no auth choice yet -> Modern Login / Sign Up / Offline screen
                // 3. After auth choice (or existing cloud session) with 0 workspaces -> Onboarding wizard
                if (workspaces.isEmpty) {
                  if (!authChoiceDone && !hasCloudUser) {
                    return AuthScreen(
                      onAuthenticated: () => ref.read(authChoiceDoneProvider.notifier).set(true),
                      onContinueOffline: () => ref.read(authChoiceDoneProvider.notifier).set(true),
                    );
                  }
                  return OnboardingScreen(
                    onDone: () => ref.read(unlockedProvider.notifier).set(true),
                  );
                }
                if ((_bioEnabled || _pinEnabled) && !unlocked) {
                  return SecurityLockScreen(
                    biometricEnabled: _bioEnabled,
                    pinEnabled: _pinEnabled,
                    onUnlocked: () => ref.read(unlockedProvider.notifier).set(true),
                  );
                }
                return const _MainShell();
              },
            ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AlphaTheme.authGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset('assets/brand/alpha_finance_logo_1024.png', width: 88, height: 88),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Alpha Finance',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Private Personal & Family Wealth',
                style: TextStyle(color: Color(0xFFA9CFC6), fontSize: 13),
              ),
              const SizedBox(height: 22),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: AlphaTheme.goldSoft, strokeWidth: 2.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MainShell extends ConsumerStatefulWidget {
  const _MainShell();

  @override
  ConsumerState<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<_MainShell> {
  static const _shareChannel = MethodChannel('com.alphafinance/share');
  final GlobalKey<ImportScreenState> _importKey = GlobalKey<ImportScreenState>();
  int tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _shareChannel.setMethodCallHandler((call) async {
      if (call.method == 'onShareReceived' && mounted) {
        setState(() => tabIndex = 2);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _importKey.currentState?.consumeSharedIntent();
        });
      }
    });
  }

  @override
  void dispose() {
    _shareChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onOpenImport: () => setState(() => tabIndex = 2),
        onOpenLedger: () => setState(() => tabIndex = 1),
        onOpenInsights: () => setState(() => tabIndex = 3),
        onOpenHub: () => setState(() => tabIndex = 4),
      ),
      const LedgerScreen(),
      ImportScreen(key: _importKey),
      const InsightsScreen(),
      const HouseholdHubScreen(),
    ];

    final borderCol = Theme.of(context).dividerTheme.color ?? AlphaTheme.lightBorder;

    return Scaffold(
      body: IndexedStack(index: tabIndex, children: pages),
      floatingActionButton: tabIndex == 2
          ? null
          : FloatingActionButton(
              tooltip: 'Quick record transaction',
              onPressed: () => showQuickAddSheet(context, ref),
              child: const Icon(Icons.add_rounded, size: 28),
            ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: borderCol, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: tabIndex,
          onDestinationSelected: (i) => setState(() => tabIndex = i),
          destinations: [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: FinanceLabel.home.of(context)),
            NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long_rounded), label: FinanceLabel.ledger.of(context)),
            NavigationDestination(icon: Icon(Icons.document_scanner_outlined), selectedIcon: Icon(Icons.document_scanner_rounded), label: FinanceLabel.add.of(context)),
            NavigationDestination(icon: Icon(Icons.pie_chart_outline_rounded), selectedIcon: Icon(Icons.pie_chart_rounded), label: FinanceLabel.analytics.of(context)),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: FinanceLabel.family.of(context)),
          ],
        ),
      ),
    );
  }
}
