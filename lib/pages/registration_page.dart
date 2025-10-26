// pages/registration_page.dart
import 'package:flutter/material.dart';
import '../database/database_helper.dart'; // Importer le helper de la BDD

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({Key? key}) : super(key: key);

  @override
  _RegistrationPageState createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isPasswordVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (_passwordController.text != _confirmPasswordController.text) {
        _showErrorSnackbar("Les mots de passe ne correspondent pas.");
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final existingUser =
            await DatabaseHelper.instance.getUserByEmail(_emailController.text);
        if (existingUser != null) {
          _showErrorSnackbar("Un compte avec cet email existe déjà.");
        } else {
          await DatabaseHelper.instance.createUser(
            _emailController.text,
            _passwordController.text,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  "Compte créé avec succès ! Vous pouvez maintenant vous connecter."),
              backgroundColor: Colors.green,
            ),
          );
          if (mounted) {
            Navigator.of(context).pop();
          }
        }
      } catch (e) {
        _showErrorSnackbar(
            "Une erreur est survenue lors de la création du compte.");
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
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
        title: const Text("Créer un compte"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Rejoignez-nous',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),

              // --- CHAMP EMAIL CORRIGÉ ---
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(), // <-- LIGNE AJOUTÉE
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Veuillez entrer un email';
                  if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value))
                    return 'Veuillez entrer un email valide';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // --- CHAMP MOT DE PASSE CORRIGÉ ---
              TextFormField(
                controller: _passwordController,
                obscureText: !_isPasswordVisible,
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: const OutlineInputBorder(), // <-- LIGNE AJOUTÉE
                  suffixIcon: IconButton(
                    icon: Icon(_isPasswordVisible
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Veuillez entrer un mot de passe';
                  if (value.length < 6)
                    return 'Le mot de passe doit faire au moins 6 caractères';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // --- CHAMP CONFIRMER MOT DE PASSE CORRIGÉ ---
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: !_isPasswordVisible,
                decoration: const InputDecoration(
                  labelText: 'Confirmer le mot de passe',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(), // <-- LIGNE AJOUTÉE
                ),
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Veuillez confirmer le mot de passe';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _isLoading ? null : _register,
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(color: Colors.white))
                    : const Text('Créer le compte',
                        style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
