// database/historique.dart
import 'package:Cave_wendkouni/database/database_helper.dart';
import 'package:Cave_wendkouni/point_de_vente_page.dart';
import 'package:Cave_wendkouni/recu_vente_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HistoriqueVentesPage extends StatefulWidget {
  const HistoriqueVentesPage({Key? key}) : super(key: key);

  @override
  _HistoriqueVentesPageState createState() => _HistoriqueVentesPageState();
}

class _HistoriqueVentesPageState extends State<HistoriqueVentesPage> {
  late Future<List<Map<String, dynamic>>> _historiqueFuture;
  final currencyFormatter =
      NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);
  final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _loadHistorique();
  }

  void _loadHistorique() {
    setState(() {
      _historiqueFuture = DatabaseHelper.instance.getHistoriqueVentes();
    });
  }

  Future<void> _voirRecu(Map<String, dynamic> vente) async {
    final int venteId = vente['id'];
    final details =
        await DatabaseHelper.instance.getDetailsPourUneVente(venteId);

    final List<PanierItem> panierSimule = details.map((detail) {
      return PanierItem(
        produit: {
          'nom': detail['nom'],
          'prix_vente': detail['prix_unitaire_vente']
        },
        quantite: detail['quantite_vendue'],
      );
    }).toList();

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => RecuVenteDialog(
          numeroVente: 'VTE-${vente['id']}',
          dateVente: DateTime.parse(vente['date_vente']),
          panier: panierSimule,
          total: (vente['montant_total'] as num).toDouble(),
          modePaiement: vente['mode_paiement'],
          montantRecu: vente['montant_recu'] as double?,
        ),
      );
    }
  }

  // ✅✅✅ NOUVELLE FONCTION POUR GÉRER LA SUPPRESSION ✅✅✅
  Future<void> _supprimerVente(int venteId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmation de suppression"),
        content: const Text(
          "Voulez-vous vraiment supprimer cette vente ?\n\nCette action est irréversible et remettra les produits en stock.",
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
        await DatabaseHelper.instance.deleteVenteEtAnnulerEffet(venteId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Vente supprimée avec succès."),
            backgroundColor: Colors.green,
          ),
        );
        _loadHistorique(); // On rafraîchit la liste des ventes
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
      appBar: AppBar(
        title: const Text("Historique des Ventes"),
        backgroundColor: const Color(0xFF00897B),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historiqueFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
                child: Text("Erreur de chargement des ventes."));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Aucune vente enregistrée."));
          }

          final ventes = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: ventes.length,
            itemBuilder: (context, index) {
              final vente = ventes[index];
              return _buildVenteCard(vente); // On utilise le nouveau widget
            },
          );
        },
      ),
    );
  }

  // ✅✅✅ WIDGET DE CARTE MIS À JOUR AVEC LE BOUTON DE SUPPRESSION ✅✅✅
  Widget _buildVenteCard(Map<String, dynamic> vente) {
    final date = DateTime.parse(vente['date_vente']);
    final formattedDate = dateFormatter.format(date);
    final statusColor = (vente['statut'] ?? '') == 'Payée'
        ? Colors.green.shade700
        : Colors.orange.shade800;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _voirRecu(vente),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
          child: Row(
            children: [
              const Icon(Icons.receipt_long,
                  color: Color(0xFF00897B), size: 30),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currencyFormatter.format(vente['montant_total']),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${vente['nom_client']} - $formattedDate",
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vente['statut'] ?? '',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () => _supprimerVente(vente['id']),
                tooltip: "Supprimer cette vente",
              ),
            ],
          ),
        ),
      ),
    );
  }
}
