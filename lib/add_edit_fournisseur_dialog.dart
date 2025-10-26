// add_edit_fournisseur_dialog.dart
import 'package:flutter/material.dart';

class AddEditFournisseurDialog extends StatefulWidget {
  final Map<String, dynamic>? fournisseur;

  const AddEditFournisseurDialog({Key? key, this.fournisseur})
      : super(key: key);

  @override
  _AddEditFournisseurDialogState createState() =>
      _AddEditFournisseurDialogState();
}

class _AddEditFournisseurDialogState extends State<AddEditFournisseurDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nomController;
  late TextEditingController _telController;
  late TextEditingController _adrController;

  @override
  void initState() {
    super.initState();
    _nomController =
        TextEditingController(text: widget.fournisseur?['nom'] ?? '');
    _telController =
        TextEditingController(text: widget.fournisseur?['telephone'] ?? '');
    _adrController =
        TextEditingController(text: widget.fournisseur?['adresse'] ?? '');
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telController.dispose();
    _adrController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final data = {
        'nom': _nomController.text.trim(),
        'telephone': _telController.text.trim(),
        'adresse': _adrController.text.trim(),
      };
      Navigator.of(context).pop(data);
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    bool isRequired = false,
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
                    TextSpan(text: ' *', style: TextStyle(color: Colors.red))
                  ]
                : [],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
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
    final isEditing = widget.fournisseur != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Container(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,

          // ------------------- DÉBUT DE LA CORRECTION -------------------
          //
          // EXPLICATION DE LA CORRECTION :
          // Le widget `Column` qui contenait le formulaire a été enveloppé
          // par un `SingleChildScrollView`.
          //
          // POURQUOI EST-CE NÉCESSAIRE ?
          // 1. Éviter l'Overflow : Le contenu du dialogue (les champs de texte,
          //    les espacements et les boutons) peut être plus haut que l'écran,
          //    surtout sur les petits appareils.
          // 2. Gérer l'apparition du clavier : Lorsque l'utilisateur touche un
          //    champ de texte, le clavier apparaît et réduit l'espace vertical
          //    disponible. Sans défilement, cela causerait une erreur
          //    "Bottom Overflowed".
          //
          // COMMENT ÇA MARCHE ?
          // `SingleChildScrollView` permet à son enfant (la `Column`) de prendre
          // tout l'espace vertical dont il a besoin, puis il n'affiche que la
          // partie visible à l'écran et permet à l'utilisateur de faire
          // défiler le reste. C'est la solution standard pour les formulaires
          // et les contenus longs.
          //
          child: SingleChildScrollView(
            child: Column(
              // mainAxisSize.min est utilisé pour que la Column s'adapte à la
              // hauteur de son contenu. C'est une bonne pratique dans un
              // SingleChildScrollView pour s'assurer que le contenu commence
              // bien en haut.
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing
                          ? 'Modifier le fournisseur'
                          : 'Nouveau fournisseur',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A253C)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 24),
                _buildTextField(
                    label: 'Nom du fournisseur',
                    controller: _nomController,
                    isRequired: true),
                const SizedBox(height: 16),
                _buildTextField(label: 'Téléphone', controller: _telController),
                const SizedBox(height: 16),
                _buildTextField(label: 'Adresse', controller: _adrController),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0)),
                          side: BorderSide(color: Colors.grey.shade300)),
                      child: const Text('Annuler',
                          style: TextStyle(
                              color: Color(0xFF344054),
                              fontWeight: FontWeight.w600)),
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
                            borderRadius: BorderRadius.circular(8.0)),
                      ),
                      child: Text(isEditing ? 'Modifier' : 'Ajouter',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // -------------------- FIN DE LA CORRECTION --------------------
        ),
      ),
    );
  }
}
