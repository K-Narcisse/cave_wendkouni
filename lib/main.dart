// main.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'splash_screen.dart';
import 'dashboard_page.dart';
import 'pages/login_page.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
late final SupabaseClient supabase;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://awywtwhdripvmdqmekhp.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImF3eXd0d2hkcmlwdm1kcW1la2hwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE1NzYxNDUsImV4cCI6MjA3NzE1MjE0NX0.t1sEXXaz1CgLXeD1Tdlvvmbw85D0JvsHW5cTxqIpA9M', // ⚠️ Remplace par la vraie clé anon de ton projet Supabase
  );

  supabase = Supabase.instance.client;

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Session? _session;

  @override
  void initState() {
    super.initState();

    // 🔥 1️⃣ Récupère la session actuelle (utile si l’utilisateur revient après un login Google)
    _session = supabase.auth.currentSession;

    // 🔥 2️⃣ Écoute tous les changements d’état d’authentification (login / logout / token refresh)
    supabase.auth.onAuthStateChange.listen((data) {
      final session = data.session;

      if (session != null) {
        // ✅ L’utilisateur vient de se connecter (ex: après Google)
        navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DashboardPage()),
          (route) => false,
        );
      } else {
        // 🚪 L’utilisateur s’est déconnecté
        navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'CAVE MAQUIS WEND-KOUNI',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00897B)),
      ),
      debugShowCheckedModeBanner: false,

      // 🏁 Si une session existe déjà → Dashboard, sinon Splash
      home: _session != null ? const DashboardPage() : const SplashScreen(),
    );
  }
}
