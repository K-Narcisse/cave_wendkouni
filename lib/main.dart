// main.dart
import 'package:Cave_wendkouni/pages/login_page.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CAVE MAQUIS WEND-KOUNI',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00897B)),
      ),
      debugShowCheckedModeBanner: false,
      // L'application démarre TOUJOURS sur le SplashScreen. C'est parfait.
      home: const SplashScreen(),
    );
  }
}
