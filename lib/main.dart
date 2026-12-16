import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/timer_screen.dart';
import 'services/alert_service.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/prefs_service.dart';
import 'spacing.dart';
import 'state/data_store.dart';
import 'state/timer_controller.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Use Firebase when it is configured (`flutterfire configure`). Otherwise,
  // or if starting it fails, run in demo mode with placeholder data.
  var demo = true;
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (!options.apiKey.contains('REPLACE_ME')) {
      await Firebase.initializeApp(options: options);
      demo = false;
    }
  } catch (e) {
    debugPrint('Firebase unavailable, starting in demo mode: $e');
  }

  final notifications = NotificationService();
  await notifications.init();
  final prefs = await PrefsService.load();

  runApp(MultiProvider(
    providers: [
      Provider<NotificationService>.value(value: notifications),
      Provider<PrefsService>.value(value: prefs),
      Provider<AlertService>(
        create: (_) => AlertService(),
        dispose: (_, a) => a.dispose(),
      ),
      Provider<AuthService>(
        create: (_) => AuthService(demo: demo),
        dispose: (_, a) => a.dispose(),
      ),
    ],
    child: const PomodoroApp(),
  ));
}

class PomodoroApp extends StatelessWidget {
  const PomodoroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pomodoro',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _AuthGate(),
    );
  }
}

/// S1: splash until Firebase tells us whether someone is logged in, then
/// either the app (logged in) or the log in flow.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return StreamBuilder<AppUser?>(
      stream: auth.userChanges,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        final user = snap.data;
        if (user == null) return AuthFlow(auth: auth);
        return _SignedIn(key: ValueKey(user.uid), user: user);
      },
    );
  }
}

/// Creates the per-user state (Firestore data and timer) once per login.
class _SignedIn extends StatefulWidget {
  const _SignedIn({super.key, required this.user});
  final AppUser user;

  @override
  State<_SignedIn> createState() => _SignedInState();
}

class _SignedInState extends State<_SignedIn> {
  late final DataStore data = DataStore(
    uid: widget.user.uid,
    name: widget.user.name,
    email: widget.user.email,
    demo: context.read<AuthService>().demo,
    prefs: context.read<PrefsService>(),
  );
  late final TimerController timer = TimerController(
    data: data,
    notifications: context.read<NotificationService>(),
    alerts: context.read<AlertService>(),
  );

  @override
  void initState() {
    super.initState();
    final notifs = context.read<NotificationService>();
    // Remember who logged in, to fill in the email on the next log in.
    context.read<PrefsService>().saveLastEmail(widget.user.email);
    timer.restore();
    notifs.requestPermission();
  }

  @override
  void dispose() {
    timer.dispose();
    data.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<DataStore>.value(value: data),
        ChangeNotifierProvider<TimerController>.value(value: timer),
      ],
      child: const HomeShell(),
    );
  }
}

/// Bottom navigation between Timer (S5), Tasks (S9), Stats (S11), Settings (S12).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final _notifications = context.read<NotificationService>();
  late int index = _notifications.takeLaunchTap()
      ? 0
      : context.read<PrefsService>().lastTab.clamp(0, _pages.length - 1);
  StreamSubscription<void>? _tapSub;

  @override
  void initState() {
    super.initState();
    _tapSub = _notifications.taps.listen((_) => _select(0));
  }

  @override
  void dispose() {
    _tapSub?.cancel();
    super.dispose();
  }

  void _select(int i) {
    setState(() => index = i);
    context.read<PrefsService>().saveLastTab(i);
  }

  static const _pages = <Widget>[
    TimerScreen(),
    TasksScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final error = context.select<DataStore, Object?>((d) => d.error);
    final demo = context.select<DataStore, bool>((d) => d.demo);
    return Scaffold(
      body: Column(
        children: [
          if (demo)
            const Material(
              color: kSoft,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.all(Spacing.sm),
                  child: Text(
                      'Demo mode: Firebase is not configured, so data is placeholder '
                      'and is not saved.',
                      style: TextStyle(fontSize: 12)),
                ),
              ),
            ),
          if (error != null)
            Material(
              color: kSoft,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.sm),
                  child: Text('Could not sync with the server: $error',
                      style: const TextStyle(fontSize: 12)),
                ),
              ),
            ),
          Expanded(child: IndexedStack(index: index, children: _pages)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.timer_outlined), label: 'Timer'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Stats'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
        ],
      ),
    );
  }
}
