// pages/login_page.dart
import 'package:Cave_wendkouni/database/database_helper.dart';
import 'package:Cave_wendkouni/splash_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late Future<void> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await DatabaseHelper.instance.database;
      // On peut augmenter un peu le délai pour que le logo soit visible plus longtemps
      await Future.delayed(const Duration(seconds: 2));
    } catch (e) {
      throw Exception("Erreur lors de l'initialisation: $e");
    }
  }

  void _navigateToNextScreen(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Widget nextPage;
        if (kIsWeb) {
          nextPage = const Scaffold(
            body: Center(
              child:
                  Text('Cette application n\'est pas compatible avec le Web.'),
            ),
          );
        } else {
          nextPage = const LoginPage();
        }
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => nextPage),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF00897B),
      body: FutureBuilder(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              !snapshot.hasError) {
            _navigateToNextScreen(context);
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Une erreur critique est survenue:\n\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            );
          }

          // --- MODIFICATION ICI : AFFICHAGE DU LOGO PENDANT LE CHARGEMENT ---
          // On remplace l'ancien indicateur de chargement par une mise en page
          // plus personnalisée avec votre logo.
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Votre logo
                Image.asset(
                  'assets/images/logo.png', // Assurez-vous que le chemin est correct
                  height: 150, // Ajustez la hauteur selon vos besoins
                ),
                const SizedBox(height: 24),
                const Text(
                  'CAVE MAQUIS WEND-KOUNI',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 48),
                // On garde un indicateur pour montrer que l'app charge toujours
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ],
            ),
          );
          // --- FIN DE LA MODIFICATION ---
        },
      ),
    );
  }
}
