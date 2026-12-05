import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'data/backend.dart';
import 'data/demo_backend.dart';
import 'data/firebase_backend.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/shell.dart';
import 'state/app_state.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Firebase reads android/app/google-services.json. If the app was built without it,
  // fall back to demo mode so it still opens and can be tried.
  Backend api;
  try {
    await Firebase.initializeApp();
    api = FirebaseBackend();
  } catch (_) {
    api = DemoBackend();
  }

  // Screenshot mode: the web demo build opens on a given screen, e.g. ?shot=home
  final shot = kIsWeb ? Uri.base.queryParameters['shot'] : null;
  if (shot != null && api is DemoBackend) await api.prepareScreenshot(shot);

  runApp(ChangeNotifierProvider(create: (_) => AppState(api, shot: shot), child: const BinGoApp()));
}

class BinGoApp extends StatelessWidget {
  const BinGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BinGo',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _Root(),
      builder: (context, child) {
        final demo = context.read<AppState>().api.isDemo;
        return Stack(children: [
          child!,
          if (demo)
            Positioned(
              top: MediaQuery.of(context).padding.top + 2,
              left: 0,
              right: 0,
              child: const IgnorePointer(
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: C.sun, borderRadius: BorderRadius.all(Radius.circular(6))),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      child: Text('DEMO MODE',
                          style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w800, color: C.forest, decoration: TextDecoration.none)),
                    ),
                  ),
                ),
              ),
            ),
        ]);
      },
    );
  }
}

/// Decides which screen to show: sign-in, profile setup, or the main app.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (!s.authKnown) return const Scaffold(backgroundColor: C.forest, body: Spinner(color: C.sun));
    if (s.user == null) return const OnboardingScreen();
    if (!s.profileKnown) return const Scaffold(body: Spinner());
    if (s.profile == null) return const ProfileSetupScreen();
    return const Shell();
  }
}
