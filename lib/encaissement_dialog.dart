// encaissement_dialog.dart
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'database/database_helper.dart';
import 'gestion_clients_page.dart';

class EncaissementDialog extends StatefulWidget {
  final Client client;

  const EncaissementDialog({Key? key, required this.client}) : super(key: key);

  @override
  State<EncaissementDialog> createState() => _EncaissementDialogState();
}

class _EncaissementDialogState extends State<EncaissementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _montantController = TextEditingController(text: '0');
  final currencyFormatter =
      NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);

  @override
  void dispose() {
    _montantController.dispose();
    super.dispose();
  }

  Future<void> _encaisser() async {
    if (_formKey.currentState!.validate()) {
      final double montant = double.tryParse(_montantController.text) ?? 0.0;

      try {
        await DatabaseHelper.instance
            .encaisserCreditClient(widget.client.id, montant);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Encaissement enregistré avec succès."),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Erreur lors de l'encaissement : $e"),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          // ------------------- DÉBUT DE LA CORRECTION -------------------
          //
          // EXPLICATION DE LA CORRECTION :
          // Le widget `Column` a été enveloppé dans un `SingleChildScrollView`.
          //
          // POURQUOI ?
          // Pour corriger l'erreur `Bottom Overflowed`. Cette erreur se produit
          // lorsque le clavier apparaît pour remplir le champ "Montant encaissé",
          // ce qui réduit l'espace vertical disponible et rend le contenu trop
          // haut pour l'écran.
          //
          // SOLUTION :
          // `SingleChildScrollView` rend son contenu déroulant. De cette façon,
          // même si le clavier est visible, l'utilisateur peut faire défiler
          // le dialogue pour voir tous les champs et boutons sans erreur.
          //
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Encaissement crédit',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    )
                  ],
                ),
                const Divider(),
                const SizedBox(height: 16),
                const Text('Client', style: TextStyle(color: Colors.grey)),
                Text(
                  widget.client.nom,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text('Crédit actuel',
                    style: TextStyle(color: Colors.grey)),
                Text(
                  currencyFormatter.format(widget.client.creditEnCours),
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade800),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _montantController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Montant encaissé (FCFA) *',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Veuillez entrer un montant.';
                    }
                    final double montant = double.tryParse(value) ?? 0.0;
                    if (montant <= 0) {
                      return 'Le montant doit être supérieur à zéro.';
                    }
                    if (montant > widget.client.creditEnCours) {
                      return 'Le montant ne peut pas dépasser le crédit actuel.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Annuler'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _encaisser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                      ),
                      child: const Text('Encaisser'),
                    ),
                  ],
                )
              ],
            ),
          ),
          // -------------------- FIN DE LA CORRECTION --------------------
        ),
      ),
    );
  }
}
