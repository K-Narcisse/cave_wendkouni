// stock_page.dart

import 'package:Cave_wendkouni/edit_product_dialog.dart';
import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'mouvement_stock_dialog.dart';
import 'historique_mouvements_page.dart';
import 'package:intl/intl.dart'; // Import pour le formatage des devises

class StockManagementPage extends StatefulWidget {
  const StockManagementPage({Key? key}) : super(key: key);

  @override
  State<StockManagementPage> createState() => _StockManagementPageState();
}

class _StockManagementPageState extends State<StockManagementPage> {
  late Future<List<Map<String, dynamic>>> _produitsFuture;

  String _searchQuery = '';
  String? _selectedCategory;

  final List<String> _categories = [
    'Toutes les catégories',
    'Biere',
    'Vin',
    'Spiritueux',
    'Soft',
    'Autres',
  ];

  // Formatteur de devise
  final currencyFormatter =
      NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _produitsFuture = _loadProduits();
  }

  Future<List<Map<String, dynamic>>> _loadProduits() async {
    return DatabaseHelper.instance.getProduits();
  }

  void _refreshProduits() {
    setState(() {
      _produitsFuture = _loadProduits();
    });
  }

  Future<void> _addProduit(Map<String, dynamic> produit) async {
    await DatabaseHelper.instance.insertProduit(produit);
    _refreshProduits();
  }

  Future<void> _updateProduit(int id, Map<String, dynamic> produit) async {
    await DatabaseHelper.instance.updateProduit(id, produit);
    _refreshProduits();
  }

  Future<void> _deleteProduit(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmation"),
        content: const Text("Voulez-vous vraiment supprimer ce produit ?"),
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

    if (confirm == true) {
      await DatabaseHelper.instance.deleteProduit(id);
      _refreshProduits();
    }
  }

  Future<void> _openMouvementDialog(Map<String, dynamic> produit) async {
    final bool? aReussi = await showDialog<bool>(
      context: context,
      builder: (context) => MouvementStockDialog(produit: produit),
    );

    if (aReussi == true && mounted) {
      _refreshProduits();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Mouvement de stock enregistré pour ${produit['nom']} ✅'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // ... Le reste du build reste identique ...
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      appBar: AppBar(
        title: const Text("Gestion du Stock"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black87,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: ElevatedButton.icon(
              onPressed: () async {
                final nouveauProduit = await showDialog<Map<String, dynamic>>(
                  context: context,
                  builder: (context) => const AddEditProductDialog(),
                );
                if (nouveauProduit != null) {
                  await _addProduit(nouveauProduit);
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Nouveau produit'),
              style: ElevatedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: const Color(0xFF00897B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _produitsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child:
                    Text("Erreur de chargement du stock: ${snapshot.error}"));
          }
          final allProduits = snapshot.data ?? [];

          final produitsFiltres = allProduits.where((p) {
            final matchNom = p['nom']
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
            final matchCat = _selectedCategory == null ||
                _selectedCategory == _categories[0] ||
                p['categorie'] == _selectedCategory;
            return matchNom && matchCat;
          }).toList();

          return _buildBody(produitsFiltres);
        },
      ),
    );
  }

  Widget _buildBody(List<Map<String, dynamic>> produitsFiltres) {
    // ... Cette fonction reste identique ...
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isMobile = constraints.maxWidth < 600;
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildSearchAndFilter(isMobile),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          spreadRadius: 2,
                          blurRadius: 5,
                          offset: const Offset(0, 3),
                        )
                      ]),
                  clipBehavior: Clip.antiAlias,
                  child: _buildTable(produitsFiltres),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchAndFilter(bool isMobile) {
    // ... Cette fonction reste identique ...
    return isMobile
        ? Column(
            children: [
              _searchField(),
              const SizedBox(height: 12),
              _categoryDropdown(),
            ],
          )
        : Row(
            children: [
              Expanded(flex: 3, child: _searchField()),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: _categoryDropdown()),
            ],
          );
  }

  Widget _searchField() {
    // ... Cette fonction reste identique ...
    return TextField(
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: InputDecoration(
        hintText: 'Rechercher un produit...',
        prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _categoryDropdown() {
    // ... Cette fonction reste identique ...
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _selectedCategory ?? _categories[0],
          icon: const Icon(Icons.keyboard_arrow_down),
          onChanged: (String? newValue) {
            setState(() {
              _selectedCategory =
                  (newValue == _categories[0]) ? null : newValue;
            });
          },
          items: _categories
              .map((c) => DropdownMenuItem<String>(
                    value: c,
                    child: Text(c),
                  ))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildTable(List<Map<String, dynamic>> produits) {
    // ... Cette fonction reste identique ...
    if (produits.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text("Aucun produit trouvé.",
              style: TextStyle(fontSize: 16, color: Colors.grey)),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(minWidth: MediaQuery.of(context).size.width),
        child: DataTable(
          border: TableBorder(
            verticalInside: BorderSide(
              width: 1,
              color: Colors.grey.shade200,
            ),
          ),
          headingRowColor: MaterialStateProperty.all(Colors.grey[100]),
          columns: const [
            DataColumn(
                label: Text('Produit',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Catégorie',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Stock',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Prix achat',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Text('Prix vente',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            DataColumn(
                label: Center(
                    child: Text('Actions',
                        style: TextStyle(fontWeight: FontWeight.bold)))),
          ],
          rows: produits.map((p) => _buildDataRow(p)).toList(),
        ),
      ),
    );
  }

  // ✅✅✅ C'EST ICI QUE LA MAGIE OPÈRE ✅✅✅
  DataRow _buildDataRow(Map<String, dynamic> p) {
    final int quantite = p['quantite'] as int? ?? 0;
    final int seuilAlerte = p['seuil_alerte'] as int? ?? 5;

    // Définir le style pour la quantité en fonction de l'état du stock
    TextStyle stockStyle;
    if (quantite <= 0) {
      stockStyle = const TextStyle(
        color: Colors.red, // Rouge si épuisé
        fontWeight: FontWeight.bold,
      );
    } else if (quantite <= seuilAlerte) {
      stockStyle = const TextStyle(
        color: Colors.orange, // Orange si en alerte
        fontWeight: FontWeight.bold,
      );
    } else {
      stockStyle = const TextStyle(color: Colors.black87); // Normal sinon
    }

    return DataRow(
      cells: [
        DataCell(Text(p['nom'] ?? '')),
        DataCell(Chip(
          label: Text(p['categorie'] ?? 'N/A'),
          backgroundColor: Colors.blue.shade50,
          labelStyle: TextStyle(color: Colors.blue.shade800),
        )),
        DataCell(
          // On applique le style défini ci-dessus
          Text('${p['quantite']} ${p['unite'] ?? ''}', style: stockStyle),
        ),
        DataCell(
          // Utilisation du currencyFormatter pour un affichage propre
          Text(currencyFormatter.format(p['prix_achat'] ?? 0)),
        ),
        DataCell(
          Text(
            currencyFormatter.format(p['prix_vente'] ?? 0),
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF00897B)),
          ),
        ),
        DataCell(
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.history, color: Colors.purple),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          HistoriqueMouvementsPage(produit: p),
                    ),
                  );
                },
                tooltip: 'Voir l\'historique',
              ),
              IconButton(
                icon: const Icon(Icons.compare_arrows, color: Colors.orange),
                onPressed: () => _openMouvementDialog(p),
                tooltip: 'Nouveau mouvement',
              ),
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () async {
                  final updated = await showDialog<Map<String, dynamic>>(
                    context: context,
                    builder: (context) => AddEditProductDialog(produit: p),
                  );
                  if (updated != null) {
                    await _updateProduit(p['id'], updated);
                  }
                },
                tooltip: 'Modifier',
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _deleteProduit(p['id']),
                tooltip: 'Supprimer',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
