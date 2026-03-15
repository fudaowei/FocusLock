import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'theme.dart';
import 'providers/session_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home_screen.dart';
import 'screens/active_session_screen.dart';
import 'screens/session_setup_screen.dart';
import 'screens/punishment_screen.dart';
import 'screens/journal_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize locale data for Chinese date formatting
  await initializeDateFormatting('zh_CN', null);

  // Enforce portrait orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppTheme.bgDark,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Try to initialize Firebase (graceful failure if not configured)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization skipped: $e');
  }

  runApp(const FocusLockApp());
}

class FocusLockApp extends StatelessWidget {
  const FocusLockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SettingsProvider()..loadSettings(),
        ),
        ChangeNotifierProvider(
          create: (_) => SessionProvider()..initialize(),
        ),
      ],
      child: MaterialApp(
        title: '专注锁',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const AppRoot(),
        routes: {
          '/home': (context) => const HomeScreen(),
          '/session_setup': (context) => const SessionSetupScreen(),
          '/journal': (context) => const JournalScreen(),
          '/history': (context) => const HistoryScreen(),
          '/settings': (context) => const SettingsScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/active_session') {
            return MaterialPageRoute(
              builder: (_) => const ActiveSessionScreen(),
              fullscreenDialog: true,
            );
          }
          if (settings.name == '/punishment') {
            final args = settings.arguments as Map<String, dynamic>?;
            return MaterialPageRoute(
              builder: (_) => PunishmentScreen(
                isEmergency: args?['isEmergency'] as bool? ?? false,
                sessionId: args?['sessionId'] as String? ?? '',
              ),
            );
          }
          return null;
        },
      ),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkActiveSession());
  }

  void _checkActiveSession() {
    final sessionProvider = context.read<SessionProvider>();
    if (sessionProvider.hasActiveSession) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const ActiveSessionScreen(),
          fullscreenDialog: true,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SessionProvider>(
      builder: (context, sessionProvider, _) {
        // If a session is active and we're not on active session screen, navigate there
        return const HomeScreen();
      },
    );
  }
}
