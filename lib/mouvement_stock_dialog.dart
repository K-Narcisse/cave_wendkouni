// mouvement_stock_dialog.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database/database_helper.dart';

class MouvementStockDialog extends StatefulWidget {
  final Map<String, dynamic> produit;

  const MouvementStockDialog({super.key, required this.produit});

  @override
  State<MouvementStockDialog> createState() => _MouvementStockDialogState();
}

class _MouvementStockDialogState extends State<MouvementStockDialog> {
  String typeMouvement = 'Entrée (Ajout)';
  final TextEditingController quantiteController = TextEditingController();
  final TextEditingController coutController = TextEditingController();

  // La valeur par défaut pour le dropdown est toujours "Sans fournisseur".
  String fournisseurSelectionne = 'Sans fournisseur';

  late int stockActuel;
  late double prixAchatActuel;

  // -- DÉBUT DE LA LOGIQUE DYNAMIQUE --
  // Variable pour stocker la liste des fournisseurs chargés depuis la BDD.
  List<Map<String, dynamic>> _fournisseurs = [];
  // Variable pour gérer l'état de chargement et afficher un indicateur.
  bool _isLoadingFournisseurs = true;
  // -- FIN DE LA LOGIQUE DYNAMIQUE --

  @override
  void initState() {
    super.initState();
    stockActuel = widget.produit['quantite'] ?? 0;
    prixAchatActuel = (widget.produit['prix_achat'] as num?)?.toDouble() ?? 0.0;

    // On lance le chargement des fournisseurs dès l'ouverture du dialogue.
    _chargerFournisseurs();
  }

  // Cette nouvelle fonction asynchrone appelle la base de données.
  Future<void> _chargerFournisseurs() async {
    // On utilise la méthode `getFournisseurs()` qui existe déjà dans votre DatabaseHelper.
    final data = await DatabaseHelper.instance.getFournisseurs();
    // On s'assure que le widget est toujours à l'écran avant de mettre à jour l'état.
    if (mounted) {
      setState(() {
        _fournisseurs = data;
        _isLoadingFournisseurs = false; // Le chargement est terminé.
      });
    }
  }

  @override
  void dispose() {
    quantiteController.dispose();
    coutController.dispose();
    super.dispose();
  }

  Future<void> _validerMouvement() async {
    final int quantite = int.tryParse(quantiteController.text) ?? 0;
    if (quantite <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez entrer une quantité valide.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (typeMouvement == 'Sortie (Retrait)' && quantite > stockActuel) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'La quantité de sortie ne peut pas dépasser le stock actuel ($stockActuel).'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final double cout = double.tryParse(coutController.text) ?? 0.0;

    try {
      await DatabaseHelper.instance.enregistrerMouvement(
        produitId: widget.produit['id'],
        type: typeMouvement,
        quantite: quantite,
        // On passe la valeur sélectionnée dans le menu déroulant.
        fournisseur: fournisseurSelectionne,
        cout: cout,
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'enregistrement : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Cette nouvelle fonction construit la liste des items pour le Dropdown.
  List<DropdownMenuItem<String>> _buildFournisseurItems() {
    // On commence toujours par l'option "Sans fournisseur".
    List<DropdownMenuItem<String>> items = [
      const DropdownMenuItem(
        value: 'Sans fournisseur',
        child: Text('Sans fournisseur'),
      ),
    ];

    // On parcourt la liste des fournisseurs récupérée de la BDD...
    for (var fournisseur in _fournisseurs) {
      // ...et on crée un DropdownMenuItem pour chacun d'eux.
      items.add(
        DropdownMenuItem(
          value: fournisseur['nom'] as String,
          child: Text(fournisseur['nom'] as String),
        ),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Mouvement de stock',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                widget.produit['nom'] ?? 'Produit sans nom',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                'Stock actuel : $stockActuel',
                style: const TextStyle(
                  color: Colors.blueAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (typeMouvement == 'Entrée (Ajout)') ...[
                const SizedBox(height: 4),
                Text(
                  'Prix d’achat moyen : ${NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0).format(prixAchatActuel)}',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const Text('Type de mouvement *',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 5),
              DropdownButtonFormField<String>(
                value: typeMouvement,
                items: const [
                  DropdownMenuItem(
                      value: 'Entrée (Ajout)', child: Text('Entrée (Ajout)')),
                  DropdownMenuItem(
                      value: 'Sortie (Retrait)',
                      child: Text('Sortie (Retrait)')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => typeMouvement = value);
                  }
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 15),
              const Text('Quantité *',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 5),
              TextField(
                controller: quantiteController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: '0',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const SizedBox(height: 15),
              if (typeMouvement == 'Entrée (Ajout)') ...[
                const Text('Fournisseur',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(height: 5),

                // WIDGET MIS À JOUR
                // On affiche soit un indicateur de chargement, soit le menu déroulant.
                _isLoadingFournisseurs
                    ? const Center(
                        child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(),
                      ))
                    : DropdownButtonFormField<String>(
                        value: fournisseurSelectionne,
                        // On appelle notre fonction dynamique pour construire la liste.
                        items: _buildFournisseurItems(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => fournisseurSelectionne = value);
                          }
                        },
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                      ),
                const SizedBox(height: 15),
                const Text('Coût unitaire d\'achat (FCFA)',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(height: 5),
                TextField(
                  controller: coutController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: '0',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
              ],
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 25, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _validerMouvement,
                    child: const Text('Valider',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
