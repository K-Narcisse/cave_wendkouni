// gestion_clients_page.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'add_edit_client_dialog.dart';
import 'database/database_helper.dart';
import 'encaissement_dialog.dart';

// Modèle de données Client (inchangé)
class Client {
  final int id;
  final String nom;
  final String telephone;
  final double creditEnCours;

  Client({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.creditEnCours,
  });

  factory Client.fromMap(Map<String, dynamic> map) {
    return Client(
      id: map['id'],
      nom: map['nom'],
      telephone: map['telephone'] ?? '',
      creditEnCours: (map['solde_credit'] as num? ?? 0.0).toDouble(),
    );
  }
}

class GestionClientsPage extends StatefulWidget {
  const GestionClientsPage({Key? key}) : super(key: key);

  @override
  _GestionClientsPageState createState() => _GestionClientsPageState();
}

class _GestionClientsPageState extends State<GestionClientsPage> {
  late Future<List<Client>> _clientsFuture;

  final currencyFormatter =
      NumberFormat.currency(locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _clientsFuture = _loadClients();
  }

  void _refreshClients() {
    setState(() {
      _clientsFuture = _loadClients();
    });
  }

  Future<List<Client>> _loadClients() async {
    final data = await DatabaseHelper.instance.getClients();
    return data.map((item) => Client.fromMap(item)).toList();
  }

  Future<void> _addClient(Map<String, dynamic> clientData) async {
    final dataToInsert = Map<String, dynamic>.from(clientData);
    dataToInsert['solde_credit'] = 0.0;
    await DatabaseHelper.instance.insertClient(dataToInsert);
    _refreshClients();
  }

  Future<void> _updateClient(int id, Map<String, dynamic> clientData) async {
    await DatabaseHelper.instance.updateClient(id, clientData);
    _refreshClients();
  }

  Future<void> _deleteClient(int id) async {
    final confirm = await _showDeleteConfirmationDialog();
    if (confirm == true) {
      await DatabaseHelper.instance.deleteClient(id);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(const SnackBar(
            content: Text("Client supprimé avec succès."),
            backgroundColor: Colors.green,
          ));
      }
      _refreshClients();
    }
  }

  void _showAddEditDialog({Client? client}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AddEditClientDialog(
          client: client != null
              ? {
                  'id': client.id,
                  'nom': client.nom,
                  'telephone': client.telephone,
                }
              : null),
    );

    if (result != null) {
      if (client != null) {
        await _updateClient(client.id, result);
      } else {
        await _addClient(result);
      }
    }
  }

  void _showEncaissementDialog(Client client) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (context) => EncaissementDialog(client: client),
    );

    if (result == true) {
      _refreshClients();
    }
  }

  Future<bool?> _showDeleteConfirmationDialog() {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
          child: Container(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.red.shade100,
                  child: Icon(Icons.warning_amber_rounded,
                      color: Colors.red.shade700, size: 30),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Supprimer le client ?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A253C),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Cette action est irréversible et supprimera toutes les données de ce client.",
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
                          backgroundColor: Colors.red.shade700,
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Client>>(
      future: _clientsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
              child:
                  Text("Erreur de chargement des clients: ${snapshot.error}"));
        }
        final clients = snapshot.data ?? [];

        return Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              Expanded(
                child: clients.isEmpty
                    ? const Center(
                        child: Text(
                            "Aucun client. Cliquez sur '+' pour en ajouter un."))
                    : _buildClientsList(clients),
              ),
            ],
          ),
        );
      },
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
              'Gestion des Clients',
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A253C)),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => _showAddEditDialog(),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Nouveau client'),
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

  Widget _buildClientsList(List<Client> clients) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16.0),
      itemCount: clients.length,
      itemBuilder: (context, index) {
        final client = clients[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: ClientCard(
            client: client,
            currencyFormatter: currencyFormatter,
            onEncaisser: () => _showEncaissementDialog(client),
            onModifier: () => _showAddEditDialog(client: client),
            onSupprimer: () => _deleteClient(client.id),
          ),
        );
      },
    );
  }
}

class ClientCard extends StatelessWidget {
  final Client client;
  final NumberFormat currencyFormatter;
  final VoidCallback onEncaisser;
  final VoidCallback onModifier;
  final VoidCallback onSupprimer;

  const ClientCard({
    Key? key,
    required this.client,
    required this.currencyFormatter,
    required this.onEncaisser,
    required this.onModifier,
    required this.onSupprimer,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bool aUnCredit = client.creditEnCours > 0;
    final Color creditColor =
        aUnCredit ? const Color(0xFFD97706) : const Color(0xFF059669);

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF101828).withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFE0F2F1),
                child: const Icon(Icons.people_alt_outlined,
                    color: Color(0xFF00796B)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      client.nom,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF101828)),
                    ),
                    if (client.telephone.isNotEmpty)
                      Text(
                        client.telephone,
                        style: const TextStyle(
                            fontSize: 14, color: Color(0xFF667085)),
                      ),
                    const SizedBox(height: 8),
                    const Text(
                      'Crédit en cours',
                      style: TextStyle(fontSize: 12, color: Color(0xFF667085)),
                    ),
                    Text(
                      currencyFormatter.format(client.creditEnCours),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: creditColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (aUnCredit) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onEncaisser,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Encaisser'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onModifier,
                  icon: const Icon(Icons.edit_outlined),
                  color: Colors.blue.shade700,
                  tooltip: 'Modifier le client',
                ),
                IconButton(
                  onPressed: onSupprimer,
                  icon: const Icon(Icons.delete_outline),
                  color: Colors.red.shade700,
                  tooltip: 'Supprimer le client',
                ),
              ],
            ),
          ] else ...[
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: onModifier,
                  icon: const Icon(Icons.edit_outlined),
                  color: Colors.blue.shade700,
                  tooltip: 'Modifier le client',
                ),
                IconButton(
                  onPressed: onSupprimer,
                  icon: const Icon(Icons.delete_outline),
                  color: Colors.red.shade700,
                  tooltip: 'Supprimer le client',
                ),
              ],
            )
          ]
        ],
      ),
    );
  }
}
