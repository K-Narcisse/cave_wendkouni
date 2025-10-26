// add_edit_client_dialog.dart
import 'package:flutter/material.dart';

class AddEditClientDialog extends StatefulWidget {
  // Le client existant (si en mode modification)
  final Map<String, dynamic>? client;

  const AddEditClientDialog({Key? key, this.client}) : super(key: key);

  @override
  _AddEditClientDialogState createState() => _AddEditClientDialogState();
}

class _AddEditClientDialogState extends State<AddEditClientDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nomController;
  late TextEditingController _telController;

  @override
  void initState() {
    super.initState();
    // Initialise les contrôleurs avec les données du client s'il existe
    _nomController = TextEditingController(text: widget.client?['nom'] ?? '');
    _telController =
        TextEditingController(text: widget.client?['telephone'] ?? '');
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telController.dispose();
    super.dispose();
  }

  // Fonction pour valider et soumettre le formulaire
  void _submit() {
    if (_formKey.currentState!.validate()) {
      final clientData = {
        'nom': _nomController.text.trim(),
        'telephone': _telController.text.trim(),
      };
      // Renvoie les données à la page précédente
      Navigator.of(context).pop(clientData);
    }
  }

  // Widget personnalisé pour créer un champ de texte avec son label
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    bool isRequired = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF344054),
              fontWeight: FontWeight.w500,
            ),
            children: isRequired
                ? const [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                          color: Colors.red, fontWeight: FontWeight.bold),
                    )
                  ]
                : [],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide:
                  const BorderSide(color: Color(0xFF00897B), width: 1.5),
            ),
          ),
          validator: isRequired
              ? (value) => value!.trim().isEmpty ? 'Ce champ est requis' : null
              : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.client != null;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
      elevation: 0,
      backgroundColor: Colors.transparent,
      // ------------------- DÉBUT DE LA CORRECTION -------------------
      //
      // EXPLICATION : Le SingleChildScrollView est maintenant l'enfant direct
      // du Dialog. C'est lui qui gère le défilement pour tout son contenu,
      // y compris le Container qui a le fond blanc et les bordures arrondies.
      // C'est la structure correcte pour éviter l'overflow.
      //
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- En-tête avec titre et bouton de fermeture ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Modifier le client' : 'Nouveau client',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A253C),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
                const Divider(height: 24),

                // --- Champs du formulaire ---
                _buildTextField(
                  controller: _nomController,
                  label: 'Nom du client',
                  isRequired: true,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _telController,
                  label: 'Téléphone',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 32),

                // --- Boutons d'action ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                      child: const Text(
                        'Annuler',
                        style: TextStyle(
                            color: Color(0xFF344054),
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00897B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        isEditing ? 'Modifier' : 'Ajouter',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      // -------------------- FIN DE LA CORRECTION --------------------
    );
  }
}
