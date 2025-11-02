// dashboard_page.dart
import 'package:Cave_wendkouni/database/database_helper.dart';
import 'package:Cave_wendkouni/gestion_clients_page.dart';
import 'package:Cave_wendkouni/pages/login_page.dart';
import 'package:Cave_wendkouni/statistiques_page.dart';
import 'package:Cave_wendkouni/stock_page.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'point_de_vente_page.dart';
import 'gestion_fournisseurs_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final FocusNode _appFocusNode = FocusNode();
  int _selectedIndex = 0;
  final ValueNotifier<int> _dashboardRefreshNotifier = ValueNotifier<int>(0);

  final List<String> _tabs = [
    "Tableau de bord",
    "Stock",
    "Vente",
    "Clients",
    "Fournisseurs",
    "Statistiques",
  ];

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('fr_FR', null);
    _initializePages();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _appFocusNode.requestFocus();
    });
  }

  void _initializePages() {
    _pages = [
      DashboardContent(refreshNotifier: _dashboardRefreshNotifier),
      const StockManagementPage(),
      PointDeVentePage(
          onVenteCompleted: () => _dashboardRefreshNotifier.value++),
      const GestionClientsPage(),
      const GestionFournisseursPage(),
      const StatistiquesPage(),
    ];
  }

  @override
  void dispose() {
    _dashboardRefreshNotifier.dispose();
    _appFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00897B),
        elevation: 0,
        toolbarHeight: 80,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              "CAVE MAQUIS WEND-KOUNI",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 20,
              ),
            ),
            Text(
              "Gestion de cave professionnelle",
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Se déconnecter',
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: Focus(
        focusNode: _appFocusNode,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_tabs.length, (index) {
                      final bool isSelected = _selectedIndex == index;
                      final icons = [
                        Icons.dashboard_outlined,
                        Icons.inventory_2_outlined,
                        Icons.point_of_sale_outlined,
                        Icons.people_alt_outlined,
                        Icons.local_shipping_outlined,
                        Icons.bar_chart_outlined,
                      ];
                      return InkWell(
                        onTap: () => setState(() => _selectedIndex = index),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 10),
                          decoration: BoxDecoration(
                            border: isSelected
                                ? const Border(
                                    bottom: BorderSide(
                                        color: Color(0xFF00897B), width: 3))
                                : null,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                icons[index],
                                color: isSelected
                                    ? const Color(0xFF00897B)
                                    : Colors.black54,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _tabs[index],
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? const Color(0xFF00897B)
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const Divider(height: 1, color: Colors.black12),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: _pages,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// --- CONTENU DU TABLEAU DE BORD ---
class DashboardContent extends StatefulWidget {
  final ValueNotifier<int> refreshNotifier;

  const DashboardContent({Key? key, required this.refreshNotifier})
      : super(key: key);

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  late Future<Map<String, dynamic>> _statsFuture;
  final NumberFormat currencyFormatter =
      NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadDashboardData();
    widget.refreshNotifier.addListener(_refreshData);
  }

  @override
  void dispose() {
    widget.refreshNotifier.removeListener(_refreshData);
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadDashboardData() async {
    final db = DatabaseHelper.instance;

    final totalProduits = await db.getNombreTotalProduits();
    final alertesStock = await db.getNombreProduitsEnAlerte();
    final ventesJour = await db.getVentesAujourdhui();
    final caJour = await db.getChiffreAffairesAujourdhui();
    final totalClients = await db.getNombreClients();
    final totalCredits = await db.getTotalCreditsEnCours();

    return {
      'totalProduits': totalProduits,
      'alertesStock': alertesStock,
      'ventesJour': ventesJour,
      'caJour': caJour,
      'totalClients': totalClients,
      'totalCredits': totalCredits,
    };
  }

  Future<void> _refreshData() async {
    if (mounted) {
      setState(() {
        _statsFuture = _loadDashboardData();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String formattedDate =
        DateFormat.yMMMMEEEEd('fr_FR').format(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Tableau de bord",
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A253C)),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.calendar_month,
                      color: Color(0xFF00897B), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      color: Color(0xFF00897B),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _statsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text("Erreur: ${snapshot.error}"));
              }

              final stats = snapshot.data ?? {};
              final totalProduits = stats['totalProduits'] ?? 0;
              final alertesStock = stats['alertesStock'] ?? 0;
              final ventesJour = stats['ventesJour'] ?? 0;
              final caJour = stats['caJour'] ?? 0.0;
              final totalClients = stats['totalClients'] ?? 0;
              final totalCredits = stats['totalCredits'] ?? 0.0;

              return RefreshIndicator(
                onRefresh: _refreshData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      _buildInfoCard(
                          title: "Produits en stock",
                          value: totalProduits.toString(),
                          icon: Icons.inventory_2_outlined,
                          color: Colors.blue.shade100,
                          borderColor: Colors.blue),
                      _buildInfoCard(
                          title: "Alertes de stock",
                          value: alertesStock.toString(),
                          subtitle: "Produits à réapprovisionner",
                          icon: Icons.warning_amber_outlined,
                          color: Colors.orange.shade100,
                          borderColor: Colors.orange),
                      _buildInfoCard(
                          title: "Ventes aujourd'hui",
                          value: ventesJour.toString(),
                          icon: Icons.shopping_cart_outlined,
                          color: Colors.green.shade100,
                          borderColor: Colors.green),
                      _buildInfoCard(
                          title: "Chiffre d'affaires (jour)",
                          value: currencyFormatter.format(caJour),
                          icon: Icons.trending_up_outlined,
                          color: Colors.teal.shade50,
                          borderColor: Colors.teal),
                      _buildInfoCard(
                          title: "Clients",
                          value: totalClients.toString(),
                          icon: Icons.people_alt_outlined,
                          color: Colors.purple.shade50,
                          borderColor: Colors.purple),
                      _buildInfoCard(
                          title: "Crédits en cours",
                          value: currencyFormatter.format(totalCredits),
                          icon: Icons.account_balance_wallet_outlined,
                          color: Colors.red.shade50,
                          borderColor: Colors.red),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// ✅ Carte responsive avec adaptation automatique des gros montants
  Widget _buildInfoCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color borderColor,
    String? subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: borderColor, width: 4)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: CircleAvatar(
          backgroundColor: color,
          radius: 25,
          child: Icon(icon, color: borderColor, size: 26),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: subtitle != null
            ? Text(subtitle, style: const TextStyle(color: Colors.black54))
            : null,
        trailing: Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
