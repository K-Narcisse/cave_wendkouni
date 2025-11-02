// pages/reset_password_page.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart'; // Pour 'supabase'
import 'login_page.dart';

class ResetPasswordPage extends StatefulWidget {
  final String email;

  const ResetPasswordPage({Key? key, required this.email}) : super(key: key);

  @override
  _ResetPasswordPageState createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;

  Future<void> _updatePassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Étape 1 : Vérifier le code (OTP)
      final response = await supabase.auth.verifyOTP(
        type: OtpType
            .recovery, // Très important : spécifie qu'on vérifie un code de récupération
        token: _codeController.text.trim(),
        email: widget.email,
      );

      // Si le code est bon, la session de l'utilisateur est temporairement active.
      if (response.session != null) {
        // Étape 2 : Mettre à jour le mot de passe de l'utilisateur maintenant authentifié
        await supabase.auth.updateUser(
          UserAttributes(
            password: _passwordController.text.trim(),
          ),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Mot de passe mis à jour avec succès !"),
              backgroundColor: Colors.green,
            ),
          );
          // Redirige vers la page de connexion après succès
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const LoginPage()),
            (route) => false,
          );
        }
      }
    } on AuthException catch (e) {
      _showErrorSnackbar(e.message);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF00897B);
    return Scaffold(
      appBar: AppBar(
        title: const Text("Nouveau mot de passe"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Un code a été envoyé à l'adresse :\n${widget.email}",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              // Champ pour le code
              TextFormField(
                controller: _codeController,
                decoration: const InputDecoration(
                    labelText: 'Code de vérification',
                    border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    (value?.isEmpty ?? true) ? 'Veuillez entrer le code' : null,
              ),
              const SizedBox(height: 16),
              // Champ pour le nouveau mot de passe
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Nouveau mot de passe',
                    border: OutlineInputBorder()),
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Veuillez entrer un nouveau mot de passe';
                  if (value.length < 6)
                    return 'Le mot de passe doit faire au moins 6 caractères';
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _isLoading ? null : _updatePassword,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Réinitialiser le mot de passe"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
