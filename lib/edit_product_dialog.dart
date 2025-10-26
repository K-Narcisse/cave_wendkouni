// edit_product_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AddEditProductDialog extends StatefulWidget {
  final Map<String, dynamic>? produit;

  const AddEditProductDialog({Key? key, this.produit}) : super(key: key);

  @override
  State<AddEditProductDialog> createState() => _AddEditProductDialogState();
}

class _AddEditProductDialogState extends State<AddEditProductDialog> {
  final _formKey = GlobalKey<FormState>();

  // Contrôleurs pour chaque champ du formulaire
  late TextEditingController _nomController;
  late TextEditingController _prixAchatController;
  late TextEditingController _prixVenteController;
  late TextEditingController _quantiteController;
  late TextEditingController _uniteController;
  late TextEditingController _seuilAlerteController;

  String? _selectedCategorie;
  final List<String> _categories = [
    'Biere',
    'Vin',
    'Spiritueux',
    'Soft',
    'Autres',
  ];

  @override
  void initState() {
    super.initState();
    final produit = widget.produit;

    _nomController = TextEditingController(text: produit?['nom'] ?? '');
    _prixAchatController =
        TextEditingController(text: produit?['prix_achat']?.toString() ?? '0');
    _prixVenteController =
        TextEditingController(text: produit?['prix_vente']?.toString() ?? '0');
    _quantiteController =
        TextEditingController(text: produit?['quantite']?.toString() ?? '0');
    _uniteController =
        TextEditingController(text: produit?['unite'] ?? 'bouteille');
    _seuilAlerteController = TextEditingController(
        text: produit?['seuil_alerte']?.toString() ?? '5');

    if (produit?['categorie'] != null &&
        _categories.contains(produit!['categorie'])) {
      _selectedCategorie = produit['categorie'];
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prixAchatController.dispose();
    _prixVenteController.dispose();
    _quantiteController.dispose();
    _uniteController.dispose();
    _seuilAlerteController.dispose();
    super.dispose();
  }

  void _onSave() {
    if (_formKey.currentState!.validate()) {
      final produit = {
        'nom': _nomController.text.trim(),
        'categorie': _selectedCategorie,
        'prix_achat': double.tryParse(_prixAchatController.text) ?? 0.0,
        'prix_vente': double.tryParse(_prixVenteController.text) ?? 0.0,
        'quantite': int.tryParse(_quantiteController.text) ?? 0,
        'unite': _uniteController.text.trim(),
        'seuil_alerte': int.tryParse(_seuilAlerteController.text) ?? 0,
      };
      Navigator.pop(context, produit);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.produit != null;
    const primaryColor = Color(0xFF00897B);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      insetPadding: const EdgeInsets.all(16.0),
      // ------------------- DÉBUT DE LA CORRECTION DÉFINITIVE -------------------
      //
      // EXPLICATION DE LA CORRECTION :
      // On enveloppe l'intégralité du contenu du dialogue (le Padding)
      // dans un SingleChildScrollView. Cela assure que, même sur un petit écran
      // en mode paysage, l'utilisateur pourra toujours faire défiler le contenu
      // (titre, formulaire, et boutons) si le clavier prend trop de place.
      //
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            // On remet mainAxisSize.min pour que la colonne prenne la hauteur
            // minimale nécessaire, ce qui est correct à l'intérieur d'un
            // SingleChildScrollView.
            mainAxisSize: MainAxisSize.min,
            children: [
              // --- TITRE DU DIALOGUE ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? "Modifier le produit" : "Nouveau produit",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 20),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.of(context).pop(),
                    splashRadius: 20,
                  ),
                ],
              ),
              const Divider(height: 24),

              // --- CORPS DU FORMULAIRE (ZONE DÉROULANTE) ---
              // Le widget `Flexible` a été retiré car il est maintenant inutile.
              Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildFormRow(
                      _buildTextField(_nomController, "Nom du produit *"),
                      _buildCategoryDropdown(),
                    ),
                    _buildFormRow(
                      _buildTextField(_prixAchatController, "Prix d'achat *",
                          isNumber: true),
                      _buildTextField(_prixVenteController, "Prix de vente *",
                          isNumber: true),
                    ),
                    _buildFormRow(
                      _buildTextField(
                          _quantiteController, "Quantité en stock *",
                          isNumber: true),
                      _buildTextField(_uniteController, "Unité *"),
                    ),
                    _buildTextField(_seuilAlerteController, "Seuil d'alerte *",
                        isNumber: true),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // --- BOUTONS D'ACTION ---
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      foregroundColor: Colors.grey.shade700,
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("Annuler"),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _onSave,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      elevation: 2,
                    ),
                    child: Text(isEditing ? "Mettre à jour" : "Ajouter"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      // -------------------- FIN DE LA CORRECTION DÉFINITIVE --------------------
    );
  }

  Widget _buildFormRow(Widget field1, Widget field2) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: field1),
          const SizedBox(width: 16),
          Expanded(child: field2),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label,
      {bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: isNumber
          ? [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))]
          : [],
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Champ obligatoire';
        }
        return null;
      },
    );
  }

  Widget _buildCategoryDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCategorie,
      hint: const Text('Sélectionner'),
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Catégorie *',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      ),
      items: _categories.map((String category) {
        return DropdownMenuItem<String>(
          value: category,
          child: Text(category),
        );
      }).toList(),
      onChanged: (newValue) {
        setState(() {
          _selectedCategorie = newValue;
        });
      },
      validator: (value) => value == null ? 'Champ obligatoire' : null,
    );
  }
}
