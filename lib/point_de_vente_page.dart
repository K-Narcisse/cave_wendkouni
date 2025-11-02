// point_de_vente_page.dart

import 'dart:ui';
import 'package:Cave_wendkouni/database/historique.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:math_expressions/math_expressions.dart';
import 'database/database_helper.dart';
import 'recu_vente_dialog.dart';

class PanierItem {
  final Map<String, dynamic> produit;
  int quantite;

  PanierItem({required this.produit, this.quantite = 1});
}

class PointDeVentePage extends StatefulWidget {
  final VoidCallback? onVenteCompleted;

  const PointDeVentePage({Key? key, this.onVenteCompleted}) : super(key: key);

  @override
  _PointDeVentePageState createState() => _PointDeVentePageState();
}

class _PointDeVentePageState extends State<PointDeVentePage> {
  List<Map<String, dynamic>> _produitsDisponibles = [];
  List<Map<String, dynamic>> _produitsFiltres = [];
  final List<PanierItem> _panier = [];
  String _modePaiement = 'Espèces';

  List<Map<String, dynamic>> _clients = [];
  int? _selectedClientId = 1;

  final _montantRecuController = TextEditingController();
  final _monnaieController = TextEditingController();

  final currencyFormatter =
      NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _chargerDonneesInitiales();
    _montantRecuController.addListener(_calculerMonnaie);
  }

  @override
  void dispose() {
    _montantRecuController.removeListener(_calculerMonnaie);
    _montantRecuController.dispose();
    _monnaieController.dispose();
    super.dispose();
  }

  Future<void> _chargerDonneesInitiales() async {
    final produitsData = (await DatabaseHelper.instance.getProduits())
        .where((p) => (p['quantite'] as int) > 0)
        .toList();
    final clientsData = await DatabaseHelper.instance.getClients();
    final clientAnonyme = {'id': 1, 'nom': 'Client anonyme'};

    if (mounted) {
      setState(() {
        _produitsDisponibles = produitsData;
        _produitsFiltres = produitsData;
        _clients = [clientAnonyme, ...clientsData];
      });
    }
  }

  void _calculerMonnaie() {
    final double montantRecu =
        double.tryParse(_montantRecuController.text) ?? 0.0;
    final double total = _sousTotal;
    final double monnaie = montantRecu - total;

    if (montantRecu > 0 && monnaie >= 0) {
      _monnaieController.text = currencyFormatter.format(monnaie);
    } else {
      _monnaieController.text = '';
    }
    setState(() {});
  }

  void _filtrerProduits(String query) {
    setState(() {
      _produitsFiltres = _produitsDisponibles.where((p) {
        final nomProduit = p['nom']?.toString().toLowerCase() ?? '';
        return nomProduit.contains(query.toLowerCase());
      }).toList();
    });
  }

  void _ajouterAuPanier(Map<String, dynamic> produit) {
    final int stockOriginal = produit['quantite'] as int? ?? 0;
    if (stockOriginal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("${produit['nom'] ?? 'Ce produit'} est épuisé."),
        backgroundColor: Colors.red.shade800,
      ));
      return;
    }
    final index =
        _panier.indexWhere((item) => item.produit['id'] == produit['id']);
    final int quantiteDansLePanier =
        (index != -1) ? _panier[index].quantite : 0;
    if (quantiteDansLePanier >= stockOriginal) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            "Stock insuffisant pour ${produit['nom'] ?? 'ce produit'}. Stock disponible: $stockOriginal"),
        backgroundColor: Colors.orange.shade800,
      ));
      return;
    }
    setState(() {
      if (index != -1) {
        _panier[index].quantite++;
      } else {
        _panier.add(PanierItem(produit: produit, quantite: 1));
      }
      _calculerMonnaie();
    });
  }

  void _retirerDuPanier(int id) {
    setState(() {
      _panier.removeWhere((item) => item.produit['id'] == id);
      _calculerMonnaie();
    });
  }

  void _mettreAJourQuantite(int id, int nouvelleQuantite) {
    final index = _panier.indexWhere((item) => item.produit['id'] == id);
    if (index == -1) return;
    final item = _panier[index];
    final int stockOriginal = item.produit['quantite'] as int? ?? 0;
    setState(() {
      if (nouvelleQuantite > stockOriginal) {
        _panier[index].quantite = stockOriginal;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "Le stock maximum pour ${item.produit['nom']} est de $stockOriginal."),
          backgroundColor: Colors.orange.shade800,
        ));
      } else if (nouvelleQuantite > 0) {
        _panier[index].quantite = nouvelleQuantite;
      } else {
        _panier.removeAt(index);
      }
      _calculerMonnaie();
    });
  }

  double get _sousTotal {
    return _panier.fold(0.0, (total, item) {
      final prix = (item.produit['prix_vente'] as num? ?? 0.0).toDouble();
      return total + (prix * item.quantite);
    });
  }

  Future<void> _finaliserVente() async {
    if (_panier.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Le panier est vide.")));
      return;
    }
    if (_modePaiement == 'Espèces') {
      final double montantRecu =
          double.tryParse(_montantRecuController.text) ?? 0.0;
      if (montantRecu < _sousTotal) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "Le montant reçu est insuffisant. Total à payer : ${currencyFormatter.format(_sousTotal)}"),
          backgroundColor: Colors.red.shade700,
        ));
        return;
      }
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Dialog(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Text("Enregistrement en cours..."),
              ],
            ),
          ),
        );
      },
    );
    try {
      final double? montantRecu = double.tryParse(_montantRecuController.text);
      final double? monnaieRendue =
          (montantRecu != null && montantRecu > _sousTotal)
              ? montantRecu - _sousTotal
              : null;

      await DatabaseHelper.instance.enregistrerVente(
        panier: _panier,
        clientId: _selectedClientId ?? 1,
        total: _sousTotal,
        modePaiement: _modePaiement,
        montantRecu: montantRecu,
        monnaieRendue: monnaieRendue,
      );

      setState(() {
        for (final itemVendu in _panier) {
          final produitId = itemVendu.produit['id'];
          final indexProduit =
              _produitsDisponibles.indexWhere((p) => p['id'] == produitId);
          if (indexProduit != -1) {
            final produitActuel =
                Map<String, dynamic>.from(_produitsDisponibles[indexProduit]);
            final stockActuel = produitActuel['quantite'] as int;
            final nouveauStock = stockActuel - itemVendu.quantite;
            produitActuel['quantite'] = nouveauStock;
            _produitsDisponibles[indexProduit] = produitActuel;
          }
        }
        _produitsDisponibles.removeWhere((p) => (p['quantite'] as int) <= 0);
        _filtrerProduits('');
      });

      if (mounted) Navigator.pop(context);
      if (mounted) {
        await showDialog(
          context: context,
          builder: (context) => RecuVenteDialog(
            numeroVente: 'VTE-${DateTime.now().millisecondsSinceEpoch}',
            dateVente: DateTime.now(),
            panier: List.from(_panier),
            total: _sousTotal,
            modePaiement: _modePaiement,
            montantRecu: montantRecu,
          ),
        );
      }
      setState(() {
        _panier.clear();
        _montantRecuController.clear();
        _monnaieController.clear();
      });

      widget.onVenteCompleted?.call();
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Erreur: $e")));
      }
    }
  }

  void _afficherCalculatrice() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20)),
          ),
          child: Calculatrice(
            onResult: (resultat) {
              _montantRecuController.text = resultat.toStringAsFixed(0);
              Navigator.of(context).pop();
            },
            initialValue: _montantRecuController.text,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text("Point de vente"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: const TextStyle(
            fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 720) {
            return _buildWideLayout();
          } else {
            return _buildNarrowLayout();
          }
        },
      ),
    );
  }

  Widget _buildWideLayout() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _buildProductSelectionPanel(isWide: true)),
          const SizedBox(width: 16),
          SizedBox(
            width: 380,
            child: _buildCartAndCheckoutPanel(isWide: true),
          ),
        ],
      ),
    );
  }

  Widget _buildNarrowLayout() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCartAndCheckoutPanel(),
          const SizedBox(height: 16),
          _buildProductSelectionPanel(),
        ],
      ),
    );
  }

  Widget _buildProductSelectionPanel({bool isWide = false}) {
    final headerAndSearch = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: const Text("Produits disponibles",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.history),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (context) => const HistoriqueVentesPage())),
                  tooltip: 'Historique des ventes',
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.refresh),
                  onPressed: _chargerDonneesInitiales,
                  tooltip: 'Rafraîchir les données',
                ),
              ],
            ),
          ),
          TextField(
            onChanged: _filtrerProduits,
            decoration: InputDecoration(
              hintText: 'Rechercher un produit...',
              prefixIcon: const Icon(Icons.search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );

    final grid = _produitsFiltres.isEmpty
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text("Aucun produit trouvé.",
                  style: TextStyle(color: Colors.grey, fontSize: 16)),
            ),
          )
        : GridView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.85,
            ),
            itemCount: _produitsFiltres.length,
            itemBuilder: (context, index) {
              final produit = _produitsFiltres[index];
              final cartItemIndex = _panier
                  .indexWhere((item) => item.produit['id'] == produit['id']);
              final int quantiteDansLePanier =
                  cartItemIndex != -1 ? _panier[cartItemIndex].quantite : 0;
              final int stockAffiche =
                  (produit['quantite'] as int? ?? 0) - quantiteDansLePanier;

              return ProductCard(
                produit: produit,
                displayedStock: stockAffiche,
                onTap: () => _ajouterAuPanier(produit),
                currencyFormatter: currencyFormatter,
              );
            },
          );

    return Container(
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: isWide
          ? ListView(
              children: [
                headerAndSearch,
                const SizedBox(height: 12),
                grid,
              ],
            )
          : Column(
              children: [
                headerAndSearch,
                const SizedBox(height: 12),
                grid,
              ],
            ),
    );
  }

  Widget _buildCartAndCheckoutPanel({bool isWide = false}) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [
          const Icon(Icons.shopping_cart_outlined, color: Color(0xFF00897B)),
          const SizedBox(width: 8),
          const Text("Panier & Paiement",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Spacer(),
          Chip(
            label: Text(
                "${_panier.length} article${_panier.length > 1 ? 's' : ''}"),
            backgroundColor: const Color(0xFFE0F2F1),
            labelStyle: const TextStyle(color: Color(0xFF00897B)),
          ),
        ]),
        const SizedBox(height: 16),
        if (_panier.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32.0),
            child: Center(
                child: Text("Le panier est vide",
                    style: TextStyle(color: Colors.grey))),
          )
        else
          Column(
              children: _panier.map((item) => _buildCartItem(item)).toList()),
        const Divider(height: 32),
        DropdownButtonFormField<int>(
          value: _selectedClientId,
          decoration: InputDecoration(
              labelText: "Client",
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
          items: _clients.map((client) {
            return DropdownMenuItem<int>(
              value: client['id'] as int,
              child: Text(client['nom'].toString()),
            );
          }).toList(),
          onChanged: (value) {
            setState(() => _selectedClientId = value);
          },
        ),
        const SizedBox(height: 16),
        const Text("Mode de paiement",
            style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        _buildPaymentMethodToggle(),
        const SizedBox(height: 16),
        if (_modePaiement == 'Espèces')
          Column(
            children: [
              TextField(
                controller: _montantRecuController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Montant reçu (FCFA)",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calculate_outlined),
                    onPressed: _afficherCalculatrice,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _monnaieController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: "Monnaie à rendre",
                  labelStyle: TextStyle(
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.bold),
                  filled: true,
                  fillColor: Colors.green.shade50,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.green.shade200)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.green.shade200)),
                ),
                style: TextStyle(
                  color: Colors.green.shade800,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        const SizedBox(height: 24),
        _buildTotalSection(),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _finaliserVente,
            icon: const Icon(Icons.shopping_cart_checkout),
            label: const Text("Finaliser la vente"),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00897B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),
      ],
    );

    if (isWide) {
      return Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: content,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: content,
    );
  }

  Widget _buildCartItem(PanierItem item) {
    final quantiteController =
        TextEditingController(text: item.quantite.toString());
    quantiteController.selection = TextSelection.fromPosition(
        TextPosition(offset: quantiteController.text.length));

    return Card(
      elevation: 0,
      color: Colors.grey.shade50,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.produit['nom'] ?? 'Produit inconnu',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                      "Prix: ${currencyFormatter.format(item.produit['prix_vente'] ?? 0.0)}",
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  Text(
                      "Total: ${currencyFormatter.format((item.produit['prix_vente'] ?? 0.0) * item.quantite)}",
                      style: const TextStyle(
                          color: Color(0xFF00897B),
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            SizedBox(
              width: 50,
              height: 35,
              child: TextField(
                controller: quantiteController,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) => _mettreAJourQuantite(
                    item.produit['id'], int.tryParse(value) ?? 1),
                decoration: InputDecoration(
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(5))),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _retirerDuPanier(item.produit['id']),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodToggle() {
    return Row(
      children: [
        Expanded(
            child: _buildToggleButton("Espèces", _modePaiement == 'Espèces')),
        const SizedBox(width: 8),
        Expanded(
            child: _buildToggleButton("Crédit", _modePaiement == 'Crédit')),
      ],
    );
  }

  Widget _buildToggleButton(String text, bool isSelected) {
    return InkWell(
      onTap: () {
        setState(() => _modePaiement = text);
        if (text == 'Crédit') {
          _montantRecuController.clear();
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE0F2F1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color:
                  isSelected ? const Color(0xFF00897B) : Colors.grey.shade300),
        ),
        child: Center(
          child: Text(text,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? const Color(0xFF00897B)
                      : Colors.grey.shade700)),
        ),
      ),
    );
  }

  // ✅✅✅ CORRECTION AVEC FITTEDBOX ✅✅✅
  Widget _buildTotalSection() {
    final montantRecu = double.tryParse(_montantRecuController.text) ?? 0.0;
    final monnaieARendre = montantRecu - _sousTotal;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text("Sous-total"),
            Text(currencyFormatter.format(_sousTotal),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text("Total",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(currencyFormatter.format(_sousTotal),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Color(0xFF00897B))),
          ]),
          if (_modePaiement == 'Espèces' && montantRecu > 0) ...[
            const Divider(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text("Montant reçu",
                  style: TextStyle(fontWeight: FontWeight.w600)),

              // EXPLICATION : On enveloppe le Text de la valeur dans un Expanded,
              // puis dans un FittedBox. Expanded garantit que le widget prend la
              // place disponible, et FittedBox réduit la taille du texte si
              // celui-ci est trop long pour cet espace.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(currencyFormatter.format(montantRecu),
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
            if (monnaieARendre >= 0) ...[
              const SizedBox(height: 4),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text("Monnaie à rendre",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.green)),

                // EXPLICATION : On applique la même logique ici. L'Expanded donne
                // une limite horizontale au FittedBox, qui peut alors faire
                // son travail de réduction de taille.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(currencyFormatter.format(monnaieARendre),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.green)),
                  ),
                ),
              ]),
            ]
          ],
        ],
      ),
    );
  }
}

class ProductCard extends StatefulWidget {
  final Map<String, dynamic> produit;
  final int displayedStock;
  final VoidCallback onTap;
  final NumberFormat currencyFormatter;

  const ProductCard({
    Key? key,
    required this.produit,
    required this.displayedStock,
    required this.onTap,
    required this.currencyFormatter,
  }) : super(key: key);

  @override
  _ProductCardState createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool estEnRupture = widget.displayedStock <= 0;
    final int seuilAlerte = widget.produit['seuil_alerte'] as int? ?? 5;
    final bool estEnAlerte =
        widget.displayedStock <= seuilAlerte && !estEnRupture;

    Color borderColor;
    Color backgroundColor;
    Color prixColor = const Color(0xFF00897B);

    if (estEnRupture) {
      borderColor = Colors.red.shade400;
      backgroundColor = Colors.red.shade50;
      prixColor = Colors.red.shade700;
    } else if (estEnAlerte) {
      borderColor = Colors.orange.shade400;
      backgroundColor = Colors.orange.shade50;
      prixColor = Colors.orange.shade700;
    } else if (_isPressed) {
      borderColor = Colors.green.shade600;
      backgroundColor = Colors.green.shade100;
    } else {
      borderColor = Colors.grey.shade300;
      backgroundColor = Colors.white;
    }

    return InkWell(
      onTap: estEnRupture ? null : widget.onTap,
      onTapDown: (_) {
        if (!estEnRupture) setState(() => _isPressed = true);
      },
      onTapUp: (_) {
        if (!estEnRupture) setState(() => _isPressed = false);
      },
      onTapCancel: () {
        if (!estEnRupture) setState(() => _isPressed = false);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.produit['nom'] ?? 'Sans nom',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              widget.produit['categorie'] ?? 'Sans catégorie',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.currencyFormatter
                    .format(widget.produit['prix_vente'] ?? 0.0),
                style: TextStyle(
                  color: prixColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                    "Stock: ${widget.displayedStock} ${widget.produit['unite'] ?? ''}",
                    style: TextStyle(
                      color: estEnRupture
                          ? Colors.red.shade700
                          : estEnAlerte
                              ? Colors.orange.shade700
                              : Colors.grey,
                      fontSize: 12,
                      fontWeight: (estEnRupture || estEnAlerte)
                          ? FontWeight.bold
                          : FontWeight.normal,
                    )),
                if (estEnAlerte) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.warning_amber,
                      color: Colors.orange.shade700, size: 14),
                ],
                if (estEnRupture) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.error_outline,
                      color: Colors.red.shade700, size: 14),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class Calculatrice extends StatefulWidget {
  final Function(double) onResult;
  final String initialValue;

  const Calculatrice(
      {Key? key, required this.onResult, this.initialValue = '0'})
      : super(key: key);

  @override
  _CalculatriceState createState() => _CalculatriceState();
}

class _CalculatriceState extends State<Calculatrice> {
  String _expression = '';
  String _resultat = '0';

  @override
  void initState() {
    super.initState();
    final initial = double.tryParse(widget.initialValue) ?? 0;
    if (initial > 0) {
      _expression = initial.toStringAsFixed(0);
      _resultat = _expression;
    }
  }

  void _onButtonPressed(String buttonText) {
    setState(() {
      if (buttonText == 'C') {
        _expression = '';
        _resultat = '0';
      } else if (buttonText == '⌫') {
        if (_expression.isNotEmpty) {
          _expression = _expression.substring(0, _expression.length - 1);
          _calculerResultat();
        }
      } else if (buttonText == '=') {
        _calculerResultat(finaliser: true);
      } else {
        _expression += buttonText;
        _calculerResultat();
      }
    });
  }

  void _calculerResultat({bool finaliser = false}) {
    try {
      String finalExpression =
          _expression.replaceAll('×', '*').replaceAll('÷', '/');
      if (finalExpression.isEmpty) {
        _resultat = '0';
        return;
      }
      Parser p = Parser();
      Expression exp = p.parse(finalExpression);
      ContextModel cm = ContextModel();
      double eval = exp.evaluate(EvaluationType.REAL, cm);
      _resultat = eval
          .toStringAsFixed(eval.truncateToDouble() == eval ? 0 : 2)
          .replaceAll(RegExp(r'\.0+$'), '');
      if (finaliser) {
        widget.onResult(eval);
      }
    } catch (e) {
      // Ne rien faire en cas d'expression invalide
    }
  }

  Widget _buildButton(String buttonText, {Color? color, Color? textColor}) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(4),
        child: ElevatedButton(
          onPressed: () => _onButtonPressed(buttonText),
          style: ElevatedButton.styleFrom(
            backgroundColor: color ?? Colors.grey.shade200,
            foregroundColor: textColor ?? Colors.black87,
            padding: const EdgeInsets.all(16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: Text(buttonText,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              alignment: Alignment.bottomRight,
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(minHeight: 150),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_expression,
                      style:
                          TextStyle(fontSize: 32, color: Colors.grey.shade600)),
                  Text(_resultat,
                      style: const TextStyle(
                          fontSize: 48, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Divider(),
            Row(children: [
              _buildButton('C',
                  color: Colors.orange.shade200,
                  textColor: Colors.orange.shade900),
              _buildButton('⌫'),
              _buildButton('÷',
                  color: const Color(0xFFE0F2F1),
                  textColor: const Color(0xFF00897B)),
            ]),
            Row(children: [
              _buildButton('7'),
              _buildButton('8'),
              _buildButton('9'),
              _buildButton('×',
                  color: const Color(0xFFE0F2F1),
                  textColor: const Color(0xFF00897B)),
            ]),
            Row(children: [
              _buildButton('4'),
              _buildButton('5'),
              _buildButton('6'),
              _buildButton('-',
                  color: const Color(0xFFE0F2F1),
                  textColor: const Color(0xFF00897B)),
            ]),
            Row(children: [
              _buildButton('1'),
              _buildButton('2'),
              _buildButton('3'),
              _buildButton('+',
                  color: const Color(0xFFE0F2F1),
                  textColor: const Color(0xFF00897B)),
            ]),
            Row(children: [
              _buildButton('0', color: Colors.white),
              _buildButton('.'),
              _buildButton('=',
                  color: const Color(0xFF00897B), textColor: Colors.white),
            ]),
          ],
        ),
      ),
    );
  }
}
