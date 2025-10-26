// historique_mouvements_page.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database/database_helper.dart';

class HistoriqueMouvementsPage extends StatefulWidget {
  final Map<String, dynamic> produit;

  const HistoriqueMouvementsPage({Key? key, required this.produit})
      : super(key: key);

  @override
  _HistoriqueMouvementsPageState createState() =>
      _HistoriqueMouvementsPageState();
}

class _HistoriqueMouvementsPageState extends State<HistoriqueMouvementsPage> {
  late Future<List<Map<String, dynamic>>> _mouvementsFuture;

  @override
  void initState() {
    super.initState();
    _loadMouvements();
  }
  
  void _loadMouvements() {
    setState(() {
      _mouvementsFuture =
        DatabaseHelper.instance.getMouvements(widget.produit['id']);
    });
  }

  Future<void> _deleteMouvement(int mouvementId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmation"),
        content: const Text(
          "Voulez-vous vraiment supprimer ce mouvement ?\n\nCette action mettra à jour le stock du produit en conséquence.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Supprimer"),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await DatabaseHelper.instance.deleteMouvementEtAnnulerEffet(mouvementId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Mouvement supprimé avec succès."),
            backgroundColor: Colors.green,
          ),
        );
        _loadMouvements();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Erreur lors de la suppression : $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Historique des mouvements",
                style: TextStyle(fontSize: 18)),
            Text(
              widget.produit['nom'] ?? 'Produit inconnu',
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF00897B),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _mouvementsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erreur de chargement de l\'historique.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 60, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'Aucun mouvement enregistré',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  Text(
                    'pour ce produit.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          final mouvements = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: mouvements.length,
            itemBuilder: (context, index) {
              final mouvement = mouvements[index];
              return _buildMouvementCard(mouvement);
            },
          );
        },
      ),
    );
  }

  // ✅✅✅ WIDGET MIS À JOUR AVEC LES LABELS EN GRAS ✅✅✅
  Widget _buildMouvementCard(Map<String, dynamic> mouvement) {
    final String type = mouvement['type'] ?? '';
    final bool isEntree = type == 'Entrée (Ajout)';
    final int quantite = mouvement['quantite'] ?? 0;
    final String fournisseur = mouvement['fournisseur'] ?? 'N/A';
    final double cout = (mouvement['cout'] as num?)?.toDouble() ?? 0.0;
    final DateTime date =
        DateTime.tryParse(mouvement['date_mouvement'] ?? '') ?? DateTime.now();
    final String dateFormatee =
        DateFormat('le dd/MM/yyyy à HH:mm', 'fr_FR').format(date);

    final String typeText = isEntree ? "ENTRÉE" : "SORTIE";
    final Color color = isEntree ? Colors.green.shade700 : Colors.orange.shade800;
    final String quantiteText = (isEntree ? '+' : '-') + quantite.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        typeText,
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            letterSpacing: 1.2),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          quantiteText,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  Text(
                    dateFormatee,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  
                  if (isEntree) ...[
                    const SizedBox(height: 8),
                    // On utilise RichText pour combiner un texte normal et un texte gras sur la même ligne.
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          // Assurez-vous que la police correspond au reste de l'app
                          fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
                        ),
                        children: [
                          const TextSpan(
                            text: 'Fournisseur : ',
                            // Le label est en gras et gris
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: fournisseur,
                            // La valeur est en gras et noire pour un meilleur contraste
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    RichText(
                      text: TextSpan(
                         style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
                        ),
                        children: [
                           const TextSpan(
                            text: 'Coût unitaire : ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: NumberFormat.currency(
                                    locale: 'fr_FR',
                                    symbol: 'FCFA',
                                    decimalDigits: 0)
                                .format(cout),
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
              onPressed: () => _deleteMouvement(mouvement['id']),
              tooltip: "Supprimer ce mouvement",
            ),
          ],
        ),
      ),
    );
  }
}