// splash_screen.dart

import 'package:flutter/material.dart';

// IMPORTANT :
// Ce fichier ne contient plus de logique de redirection.
// Son seul rôle est d'afficher le logo et une animation de chargement.
// Toute la logique de navigation (aller à LoginPage ou DashboardPage)
// est maintenant gérée par le StreamBuilder dans le fichier main.dart.

class SplashScreen extends StatelessWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF00897B),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Votre logo
            // Assurez-vous que le fichier 'logo.png' existe bien dans 'assets/images/'
            Image.asset('assets/images/logo.png', height: 150),
            const SizedBox(height: 24),
            // Le nom de votre application
            const Text(
              'CAVE MAQUIS WEND-KOUNI',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 48),
            // L'indicateur de chargement
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
