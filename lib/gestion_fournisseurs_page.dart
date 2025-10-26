// gestion_fournisseurs_page.dart
import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'add_edit_fournisseur_dialog.dart'; // Importez le nouveau dialogue

// Le modèle de données (inchangé)
class Fournisseur {
  final int id;
  final String nom;
  final String telephone;
  final String? adresse;

  Fournisseur({
    required this.id,
    required this.nom,
    required this.telephone,
    this.adresse,
  });

  factory Fournisseur.fromMap(Map<String, dynamic> map) {
    return Fournisseur(
      id: map['id'],
      nom: map['nom'],
      telephone: map['telephone'] ?? '',
      adresse: map['adresse'],
    );
  }
}

class GestionFournisseursPage extends StatefulWidget {
  const GestionFournisseursPage({Key? key}) : super(key: key);

  @override
  State<GestionFournisseursPage> createState() =>
      _GestionFournisseursPageState();
}

class _GestionFournisseursPageState extends State<GestionFournisseursPage> {
  late Future<List<Fournisseur>> _fournisseursFuture;

  @override
  void initState() {
    super.initState();
    _fournisseursFuture = _loadFournisseurs();
  }

  // --- LOGIQUE DE GESTION DES DONNÉES ---
  void _refresh() {
    setState(() {
      _fournisseursFuture = _loadFournisseurs();
    });
  }

  Future<List<Fournisseur>> _loadFournisseurs() async {
    final data = await DatabaseHelper.instance.getFournisseurs();
    return data.map((m) => Fournisseur.fromMap(m)).toList();
  }

  Future<void> _addFournisseur(Map<String, dynamic> data) async {
    await DatabaseHelper.instance.insertFournisseur(data);
    _refresh();
  }

  Future<void> _updateFournisseur(int id, Map<String, dynamic> data) async {
    await DatabaseHelper.instance.updateFournisseur(id, data);
    _refresh();
  }

  Future<void> _deleteFournisseur(int id) async {
    final confirm = await _showDeleteConfirmationDialog();
    if (confirm == true) {
      await DatabaseHelper.instance.deleteFournisseur(id);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(const SnackBar(
            content: Text("Fournisseur supprimé avec succès."),
            backgroundColor: Colors.green,
          ));
      }
      _refresh();
    }
  }

  // --- DIALOGUES ---
  void _showAddEditDialog({Fournisseur? fournisseur}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AddEditFournisseurDialog(
        fournisseur: fournisseur != null
            ? {
                'id': fournisseur.id,
                'nom': fournisseur.nom,
                'telephone': fournisseur.telephone,
                'adresse': fournisseur.adresse
              }
            : null,
      ),
    );

    if (result != null) {
      if (fournisseur == null) {
        await _addFournisseur(result);
      } else {
        await _updateFournisseur(fournisseur.id, result);
      }
    }
  }

  Future<bool?> _showDeleteConfirmationDialog() {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        // Ce dialogue est maintenant stylisé comme celui des clients
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.warning_amber_rounded,
                      color: Colors.red, size: 32),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Supprimer le fournisseur ?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A253C),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Cette action est irréversible et supprimera toutes les données de ce fournisseur.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 24),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0)),
                        ),
                        child: const Text('Annuler',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF344054))),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0)),
                          elevation: 0,
                        ),
                        child: const Text('Supprimer',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- CONSTRUCTION DE L'INTERFACE ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: FutureBuilder<List<Fournisseur>>(
        future: _fournisseursFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}'));
          }
          final fournisseurs = snapshot.data ?? [];
          return Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                Expanded(
                  child: fournisseurs.isEmpty
                      ? const Center(
                          child: Text(
                              "Aucun fournisseur. Cliquez sur '+' pour en ajouter un."))
                      : _buildGrid(fournisseurs),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Text(
              'Gestion des Fournisseurs',
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A253C)),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => _showAddEditDialog(),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Nouveau fournisseur'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A75D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<Fournisseur> fournisseurs) {
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 16.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.95,
      ),
      itemCount: fournisseurs.length,
      itemBuilder: (context, index) {
        final f = fournisseurs[index];
        return FournisseurCard(
          fournisseur: f,
          onModifier: () => _showAddEditDialog(fournisseur: f),
          onSupprimer: () => _deleteFournisseur(f.id),
        );
      },
    );
  }
}

// ✅✅✅ WIDGET DE CARTE ENTIÈREMENT REPENSÉ ✅✅✅
class FournisseurCard extends StatelessWidget {
  final Fournisseur fournisseur;
  final VoidCallback onModifier;
  final VoidCallback onSupprimer;

  const FournisseurCard({
    Key? key,
    required this.fournisseur,
    required this.onModifier,
    required this.onSupprimer,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Colors.grey.shade50],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ligne du haut : avatar + menu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: const Color(0xFF16A75D).withOpacity(0.1),
                  child: const Icon(
                    Icons.local_shipping_outlined,
                    color: Color(0xFF16A75D),
                    size: 28,
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, color: Colors.grey.shade600),
                  onSelected: (value) {
                    if (value == 'modifier') onModifier();
                    if (value == 'supprimer') onSupprimer();
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'modifier',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined, size: 20),
                        title: Text('Modifier'),
                      ),
                    ),
                    const PopupMenuItem<String>(
                      value: 'supprimer',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline,
                            size: 20, color: Colors.red),
                        title: Text('Supprimer',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Nom du fournisseur
            Text(
              fournisseur.nom,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A253C),
              ),
            ),

            const SizedBox(height: 6),

            // Téléphone avec icône
            Row(
              children: [
                const Icon(Icons.phone_outlined, color: Colors.grey, size: 16),
                const SizedBox(width: 6),
                Text(
                  fournisseur.telephone.isNotEmpty
                      ? fournisseur.telephone
                      : 'Non renseigné',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Adresse avec icône
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined,
                    color: Colors.grey, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    fournisseur.adresse ?? 'Adresse non spécifiée',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
