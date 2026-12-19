import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'l10n/app_localizations.dart';
import 'screens/agent/agent_home_screen.dart';
import 'screens/customer/customer_home_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/team/team_home_screen.dart';
import 'screens/welcome_screen.dart';
import 'state/auth_state.dart';
import 'state/customer_draft.dart';
import 'state/locale_state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient(TokenStorage());
  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider(create: (_) => AuthState(api)..init()),
        ChangeNotifierProvider(create: (_) => LocaleState()..load()),
        ChangeNotifierProvider(create: (_) => CustomerDraft()),
      ],
      child: const AgccApp(),
    ),
  );
}

class AgccApp extends StatefulWidget {
  const AgccApp({super.key});

  @override
  State<AgccApp> createState() => _AgccAppState();
}

class _AgccAppState extends State<AgccApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthState _auth = context.read<AuthState>();
  String? _userId;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  /// On sign-in, sign-out or session expiry, drop any pushed screens (login forms,
  /// detail pages) so the root shows the right home screen.
  void _onAuthChanged() {
    final id = _auth.user?.id;
    if (id != _userId) {
      _userId = id;
      _navigatorKey.currentState?.popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.select<LocaleState, Locale>((s) => s.locale);
    return MaterialApp(
      title: 'AG Capital Connect',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      theme: buildTheme(),
      // Languages without an app_<code>.arb yet fall back to English.
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) =>
          MediaQuery.withClampedTextScaling(maxScaleFactor: 2.0, child: child!),
      home: const _RootGate(),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (auth.initializing) {
      return const SplashScreen();
    }
    final user = auth.user;
    if (user == null) return const WelcomeScreen();
    return switch (user.role) {
      'customer' => const CustomerHomeScreen(),
      'agent' => const AgentHomeScreen(),
      _ => const TeamHomeScreen(),
    };
  }
}
