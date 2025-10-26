// statistiques_page.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database/database_helper.dart'; // Importez votre helper de BDD

// Énumération pour gérer le filtre de période
enum PeriodeFiltre { aujourdhui, septJours, trenteJours }

// Classe pour contenir toutes les données de statistiques en un seul objet
class StatistiquesData {
  final double chiffreAffaires;
  final double benefices;
  final int nombreVentes;
  final int totalProduitsVendus;
  final double margeMoyenne;
  final List<Map<String, dynamic>> evolutionVentes;
  final List<Map<String, dynamic>> produitsPlusVendus;

  StatistiquesData({
    required this.chiffreAffaires,
    required this.benefices,
    required this.nombreVentes,
    required this.totalProduitsVendus,
    required this.margeMoyenne,
    required this.evolutionVentes,
    required this.produitsPlusVendus,
  });
}

class StatistiquesPage extends StatefulWidget {
  const StatistiquesPage({Key? key}) : super(key: key);

  @override
  _StatistiquesPageState createState() => _StatistiquesPageState();
}

class _StatistiquesPageState extends State<StatistiquesPage> {
  PeriodeFiltre _periodeSelectionnee = PeriodeFiltre.septJours;
  late Future<StatistiquesData> _statsFuture;

  final currencyFormatter =
      NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);
  final percentFormatter = NumberFormat.percentPattern('fr_FR');

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStatistiques();
  }

  Future<StatistiquesData> _loadStatistiques() async {
    final now = DateTime.now();
    DateTime dateDebut;
    final dateFin = DateTime(now.year, now.month, now.day, 23, 59, 59);

    switch (_periodeSelectionnee) {
      case PeriodeFiltre.aujourdhui:
        dateDebut = DateTime(now.year, now.month, now.day);
        break;
      case PeriodeFiltre.septJours:
        dateDebut = now.subtract(const Duration(days: 6));
        dateDebut = DateTime(dateDebut.year, dateDebut.month, dateDebut.day);
        break;
      case PeriodeFiltre.trenteJours:
        dateDebut = now.subtract(const Duration(days: 29));
        dateDebut = DateTime(dateDebut.year, dateDebut.month, dateDebut.day);
        break;
    }

    final dateDebutStr = dateDebut.toIso8601String();
    final dateFinStr = dateFin.toIso8601String();

    final results = await Future.wait([
      DatabaseHelper.instance
          .getStatistiquesPourPeriode(dateDebutStr, dateFinStr),
      DatabaseHelper.instance
          .getEvolutionVentesPourPeriode(dateDebutStr, dateFinStr),
      DatabaseHelper.instance
          .getProduitsPlusVendusPourPeriode(dateDebutStr, dateFinStr),
    ]);

    final statsGenerales = results[0] as Map<String, dynamic>;
    final evolution = results[1] as List<Map<String, dynamic>>;
    final plusVendus = results[2] as List<Map<String, dynamic>>;

    final double chiffreAffaires = statsGenerales['chiffreAffaires'];
    final double benefices = statsGenerales['benefices'];
    final double margeMoyenne =
        (chiffreAffaires > 0) ? (benefices / chiffreAffaires) : 0.0;

    return StatistiquesData(
      chiffreAffaires: chiffreAffaires,
      benefices: benefices,
      nombreVentes: statsGenerales['nombreVentes'],
      totalProduitsVendus: statsGenerales['totalProduitsVendus'],
      margeMoyenne: margeMoyenne,
      evolutionVentes: evolution,
      produitsPlusVendus: plusVendus,
    );
  }

  void _onFiltreChanged(PeriodeFiltre? newValue) {
    if (newValue != null && newValue != _periodeSelectionnee) {
      setState(() {
        _periodeSelectionnee = newValue;
        _statsFuture = _loadStatistiques();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      body: FutureBuilder<StatistiquesData>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                  "Erreur de chargement des statistiques:\n${snapshot.error}",
                  textAlign: TextAlign.center),
            ));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("Aucune donnée disponible."));
          }

          final stats = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _statsFuture = _loadStatistiques();
              });
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildCartesStatistiques(stats),
                  const SizedBox(height: 24),
                  _buildEvolutionVentes(stats.evolutionVentes),
                  const SizedBox(height: 24),
                  _buildProduitsPlusVendus(stats.produitsPlusVendus),
                  const SizedBox(height: 24),
                  _buildResumePeriode(stats),
                  const SizedBox(height: 24),
                ],
              ),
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
          const Text('Statistiques',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A253C))),
          _buildFiltrePeriode(),
        ],
      ),
    );
  }

  Widget _buildFiltrePeriode() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<PeriodeFiltre>(
          value: _periodeSelectionnee,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
          items: const [
            DropdownMenuItem(
                value: PeriodeFiltre.aujourdhui, child: Text("Aujourd'hui")),
            DropdownMenuItem(
                value: PeriodeFiltre.septJours,
                child: Text("7 derniers jours")),
            DropdownMenuItem(
                value: PeriodeFiltre.trenteJours,
                child: Text("30 derniers jours")),
          ],
          onChanged: _onFiltreChanged,
        ),
      ),
    );
  }

  Widget _buildCartesStatistiques(StatistiquesData stats) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _StatCard(
            titre: 'Chiffre d\'affaires',
            valeur: currencyFormatter.format(stats.chiffreAffaires),
            couleur: Colors.green,
            icone: Icons.attach_money),
        _StatCard(
            titre: 'Bénéfices',
            valeur: currencyFormatter.format(stats.benefices),
            couleur: stats.benefices >= 0 ? Colors.green : Colors.red,
            icone: Icons.trending_up,
            valeurNegative: stats.benefices < 0),
        _StatCard(
            titre: 'Nombre de ventes',
            valeur: stats.nombreVentes.toString(),
            couleur: Colors.blue,
            icone: Icons.shopping_cart),
        _StatCard(
            titre: 'Produits vendus',
            valeur: stats.totalProduitsVendus.toString(),
            couleur: Colors.orange,
            icone: Icons.inventory_2),
      ],
    );
  }

  Widget _buildEvolutionVentes(List<Map<String, dynamic>> evolutionData) {
    double maxTotal = 1.0;
    if (evolutionData.isNotEmpty) {
      maxTotal = evolutionData
          .map((e) => (e['total_jour'] as num).toDouble())
          .reduce((a, b) => a > b ? a : b);
      if (maxTotal == 0) maxTotal = 1.0;
    }
    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Évolution des ventes',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            if (evolutionData.isEmpty)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Text("Aucune vente pour cette période."))),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: evolutionData.length,
              separatorBuilder: (context, index) => const SizedBox(height: 20),
              itemBuilder: (context, index) {
                final data = evolutionData[index];
                return _BarreVente(
                  date: DateFormat('dd/MM/yyyy', 'fr_FR')
                      .format(DateTime.parse(data['jour'])),
                  nombreVentes: data['nombre_ventes'],
                  montant: (data['total_jour'] as num).toDouble(),
                  pourcentage:
                      (data['total_jour'] as num).toDouble() / maxTotal,
                  formatter: currencyFormatter,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProduitsPlusVendus(List<Map<String, dynamic>> produitsData) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Produits les plus vendus',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            if (produitsData.isEmpty)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Text("Aucun produit vendu pour cette période."))),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: produitsData.length,
              separatorBuilder: (context, index) => const Divider(height: 24),
              itemBuilder: (context, index) {
                final produit = produitsData[index];
                return _ProduitVenduItem(
                  index: index + 1,
                  nom: produit['nom'],
                  categorie: produit['categorie'],
                  montant: (produit['total_revenu'] as num).toDouble(),
                  quantite:
                      "${produit['total_quantite']} ${produit['unite']}(s)",
                  formatter: currencyFormatter,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResumePeriode(StatistiquesData stats) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.0),
        gradient: LinearGradient(
          colors: [Colors.teal.shade400, Colors.teal.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withOpacity(0.3),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Résumé de la période',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ResumeItem(
                  titre: 'Chiffre d\'affaires',
                  valeur: currencyFormatter.format(stats.chiffreAffaires)),
              _ResumeItem(
                  titre: 'Bénéfices',
                  valeur: currencyFormatter.format(stats.benefices),
                  valeurNegative: stats.benefices < 0),
              _ResumeItem(
                  titre: 'Marge moyenne',
                  valeur: percentFormatter.format(stats.margeMoyenne),
                  valeurNegative: stats.margeMoyenne < 0),
              _ResumeItem(
                  titre: 'Ventes', valeur: stats.nombreVentes.toString()),
            ],
          )
        ],
      ),
    );
  }
}

// ---- WIDGETS PERSONNALISÉS POUR CETTE PAGE ----

class _StatCard extends StatelessWidget {
  final String titre;
  final String valeur;
  final Color couleur;
  final IconData icone;
  final bool valeurNegative;

  const _StatCard(
      {required this.titre,
      required this.valeur,
      required this.couleur,
      required this.icone,
      this.valeurNegative = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              spreadRadius: 1,
              offset: const Offset(0, 5))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(titre,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    valeur,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: valeurNegative
                            ? Colors.red.shade700
                            : const Color(0xFF1A253C)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                CircleAvatar(
                    radius: 18,
                    backgroundColor: couleur.withOpacity(0.15),
                    child: Icon(icone, color: couleur, size: 20))
              ],
            )
          ],
        ),
      ),
    );
  }
}

class _BarreVente extends StatelessWidget {
  final String date;
  final int nombreVentes;
  final double montant;
  final double pourcentage;
  final NumberFormat formatter;

  const _BarreVente(
      {required this.date,
      required this.nombreVentes,
      required this.montant,
      required this.pourcentage,
      required this.formatter});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(date,
                style: const TextStyle(color: Colors.grey, fontSize: 14)),
            Text('$nombreVentes vente${nombreVentes > 1 ? 's' : ''}',
                style:
                    const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final double barWidth =
                constraints.maxWidth * (pourcentage.isNaN ? 0 : pourcentage);
            const double barHeight = 28.0;

            return Stack(
              clipBehavior: Clip
                  .none, // Permet au texte de "déborder" visuellement si besoin
              children: [
                Container(
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  height: barHeight,
                  width: barWidth,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00897B),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatter.format(montant),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                  color: Colors.black26,
                                  blurRadius: 2,
                                  offset: Offset(1, 1))
                            ]),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ProduitVenduItem extends StatelessWidget {
  final int index;
  final String nom;
  final String categorie;
  final double montant;
  final String quantite;
  final NumberFormat formatter;
  const _ProduitVenduItem(
      {required this.index,
      required this.nom,
      required this.categorie,
      required this.montant,
      required this.quantite,
      required this.formatter});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      CircleAvatar(
          radius: 18,
          backgroundColor: Colors.blue.shade50,
          child: Text(index.toString(),
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.blue.shade800))),
      const SizedBox(width: 12),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(nom,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(categorie, style: TextStyle(color: Colors.grey.shade600)),
      ])),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(formatter.format(montant),
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal)),
        Text(quantite, style: TextStyle(color: Colors.grey.shade600)),
      ]),
    ]);
  }
}

class _ResumeItem extends StatelessWidget {
  final String titre;
  final String valeur;
  final bool valeurNegative;

  const _ResumeItem(
      {required this.titre, required this.valeur, this.valeurNegative = false});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.8), fontSize: 13)),
          const SizedBox(height: 4),
          Text(
            valeur,
            style: TextStyle(
                color: valeurNegative ? Colors.red.shade200 : Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
