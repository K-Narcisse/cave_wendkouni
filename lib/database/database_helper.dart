// database/database_helper.dart

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../point_de_vente_page.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static sql.Database? _database;

  DatabaseHelper._init();

  Future<sql.Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('cave_wendkouni.db');
    return _database!;
  }

  Future<sql.Database> _initDB(String filePath) async {
    final dbPath = await sql.getDatabasesPath();
    final path = join(dbPath, filePath);
    return await sql.openDatabase(
      path,
      version: 8, // VERSION FINALE POUR LA GESTION DES UTILISATEURS
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  // --- SÉCURITÉ : GESTION DES MOTS DE PASSE ---
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  bool verifyPassword(String password, String hashedPassword) {
    return _hashPassword(password) == hashedPassword;
  }

  // --- GESTION DES UTILISATEURS ---
  Future<int> createUser(String email, String password) async {
    final db = await instance.database;
    return db.insert('users', {
      'email': email.toLowerCase(),
      'password_hash': _hashPassword(password),
    });
  }

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await instance.database;
    final res = await db
        .query('users', where: 'email = ?', whereArgs: [email.toLowerCase()]);
    return res.isNotEmpty ? res.first : null;
  }

  Future _createDB(sql.Database db, int version) async {
    await db.execute('''
      CREATE TABLE produits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nom TEXT NOT NULL,
        categorie TEXT NOT NULL,
        prix_achat REAL NOT NULL,
        prix_vente REAL NOT NULL,
        quantite INTEGER NOT NULL CHECK (quantite >= 0),
        unite TEXT NOT NULL,
        seuil_alerte INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE mouvements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produit_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        quantite INTEGER NOT NULL,
        fournisseur TEXT,
        cout REAL,
        date_mouvement TEXT NOT NULL,
        FOREIGN KEY (produit_id) REFERENCES produits (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nom TEXT NOT NULL,
        telephone TEXT,
        solde_credit REAL NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE fournisseurs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nom TEXT NOT NULL,
        telephone TEXT,
        adresse TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE ventes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER,
        date_vente TEXT NOT NULL,
        montant_total REAL NOT NULL,
        mode_paiement TEXT NOT NULL,
        statut TEXT NOT NULL,
        montant_recu REAL,
        monnaie_rendue REAL,
        FOREIGN KEY (client_id) REFERENCES clients (id)
      )
    ''');
    await db.execute('''
      CREATE TABLE details_vente (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vente_id INTEGER NOT NULL,
        produit_id INTEGER NOT NULL,
        quantite_vendue INTEGER NOT NULL,
        prix_unitaire_vente REAL NOT NULL,
        FOREIGN KEY (vente_id) REFERENCES ventes (id) ON DELETE CASCADE,
        FOREIGN KEY (produit_id) REFERENCES produits (id)
      )
    ''');
    await db.insert('clients', {'nom': 'Client anonyme', 'telephone': ''});

    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL
      )
    ''');
  }

  Future _onUpgrade(sql.Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS mouvements (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          produit_id INTEGER NOT NULL,
          type TEXT NOT NULL,
          quantite INTEGER NOT NULL,
          fournisseur TEXT,
          cout REAL,
          date_mouvement TEXT NOT NULL,
          FOREIGN KEY (produit_id) REFERENCES produits (id) ON DELETE CASCADE
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute(
          "ALTER TABLE produits ADD COLUMN unite TEXT NOT NULL DEFAULT 'bouteille'");
      await db.execute(
          "ALTER TABLE produits ADD COLUMN seuil_alerte INTEGER NOT NULL DEFAULT 5");
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS clients (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nom TEXT NOT NULL,
          telephone TEXT,
          solde_credit REAL NOT NULL DEFAULT 0
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ventes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          client_id INTEGER,
          date_vente TEXT NOT NULL,
          montant_total REAL NOT NULL,
          mode_paiement TEXT NOT NULL,
          statut TEXT NOT NULL,
          FOREIGN KEY (client_id) REFERENCES clients (id)
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS details_vente (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          vente_id INTEGER NOT NULL,
          produit_id INTEGER NOT NULL,
          quantite_vendue INTEGER NOT NULL,
          prix_unitaire_vente REAL NOT NULL,
          FOREIGN KEY (vente_id) REFERENCES ventes (id) ON DELETE CASCADE,
          FOREIGN KEY (produit_id) REFERENCES produits (id)
        )
      ''');
      final anomymeExists = await db
          .query('clients', where: 'nom = ?', whereArgs: ['Client anonyme']);
      if (anomymeExists.isEmpty) {
        await db.insert('clients', {'nom': 'Client anonyme', 'telephone': ''});
      }
    }
    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS fournisseurs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nom TEXT NOT NULL,
          telephone TEXT,
          adresse TEXT
        )
      ''');
    }
    if (oldVersion < 6) {
      await db.execute("ALTER TABLE ventes ADD COLUMN montant_recu REAL");
      await db.execute("ALTER TABLE ventes ADD COLUMN monnaie_rendue REAL");
    }
    if (oldVersion < 7) {
      await db.execute(
          'CREATE TABLE clients_new (id INTEGER PRIMARY KEY AUTOINCREMENT, nom TEXT NOT NULL, telephone TEXT, solde_credit REAL NOT NULL DEFAULT 0)');
      await db.execute(
          'INSERT INTO clients_new (id, nom, telephone, solde_credit) SELECT id, nom, telephone, solde_credit FROM clients');
      await db.execute('DROP TABLE clients');
      await db.execute('ALTER TABLE clients_new RENAME TO clients');

      final anomymeExists = await db
          .query('clients', where: 'nom = ?', whereArgs: ['Client anonyme']);
      if (anomymeExists.isEmpty) {
        await db.insert('clients', {'nom': 'Client anonyme', 'telephone': ''});
      }
    }
    if (oldVersion < 8) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          email TEXT NOT NULL UNIQUE,
          password_hash TEXT NOT NULL
        )
      ''');
      final adminExists = await db
          .query('users', where: 'email = ?', whereArgs: ['admin@test.com']);
      if (adminExists.isEmpty) {
        await db.insert('users', {
          'email': 'admin@test.com',
          'password_hash': _hashPassword('password'),
        });
      }
    }
  }

  Future<int> insertProduit(Map<String, dynamic> produit) async {
    final db = await instance.database;
    return await db.insert('produits', produit);
  }

  Future<int> updateProduit(int id, Map<String, dynamic> produit) async {
    final db = await instance.database;
    return await db
        .update('produits', produit, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getProduits() async {
    final db = await instance.database;
    final results = await db.query('produits', orderBy: 'nom COLLATE NOCASE');
    return results;
  }

  Future<Map<String, dynamic>?> getProduitById(int id) async {
    final db = await instance.database;
    final results =
        await db.query('produits', where: 'id = ?', whereArgs: [id]);
    if (results.isNotEmpty) return results.first;
    return null;
  }

  Future<int> deleteProduit(int id) async {
    final db = await instance.database;
    return await db.delete('produits', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> enregistrerMouvement({
    required int produitId,
    required String type,
    required int quantite,
    String? fournisseur,
    double? cout,
  }) async {
    final db = await instance.database;
    final produit = await getProduitById(produitId);
    if (produit == null) return;

    int stockActuel = produit['quantite'] as int;
    double prixAchatActuel = (produit['prix_achat'] as num? ?? 0.0).toDouble();
    int nouveauStock = stockActuel;
    double nouveauPrixAchat = prixAchatActuel;

    if (type == 'Entrée (Ajout)') {
      nouveauStock += quantite;
      if (nouveauStock > 0) {
        nouveauPrixAchat =
            ((stockActuel * prixAchatActuel) + (quantite * (cout ?? 0))) /
                nouveauStock;
      } else {
        nouveauPrixAchat = cout ?? 0;
      }
    } else if (type == 'Sortie (Retrait)') {
      nouveauStock -= quantite;
      if (nouveauStock < 0) nouveauStock = 0;
    }

    await db.transaction((txn) async {
      await txn.update('produits',
          {'quantite': nouveauStock, 'prix_achat': nouveauPrixAchat},
          where: 'id = ?', whereArgs: [produitId]);
      await txn.insert('mouvements', {
        'produit_id': produitId,
        'type': type,
        'quantite': quantite,
        'fournisseur': fournisseur ?? 'Sans fournisseur',
        'cout': cout ?? 0,
        'date_mouvement': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<List<Map<String, dynamic>>> getMouvements(int produitId) async {
    final db = await instance.database;
    return await db.query('mouvements',
        where: 'produit_id = ?',
        whereArgs: [produitId],
        orderBy: 'date_mouvement DESC');
  }

  Future<void> deleteMouvementEtAnnulerEffet(int mouvementId) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      final mouvements = await txn
          .query('mouvements', where: 'id = ?', whereArgs: [mouvementId]);
      if (mouvements.isEmpty) return;
      final mouvement = mouvements.first;
      final produitId = mouvement['produit_id'] as int;
      final type = mouvement['type'] as String;
      final quantite = mouvement['quantite'] as int;
      String operation =
          (type == 'Entrée (Ajout)') ? 'quantite - ?' : 'quantite + ?';
      await txn.rawUpdate(
          'UPDATE produits SET quantite = $operation WHERE id = ?',
          [quantite, produitId]);
      await txn.delete('mouvements', where: 'id = ?', whereArgs: [mouvementId]);
    });
  }

  Future<void> encaisserCreditClient(int clientId, double montant) async {
    final db = await instance.database;
    await db.rawUpdate(
      'UPDATE clients SET solde_credit = solde_credit - ? WHERE id = ?',
      [montant, clientId],
    );
  }

  Future<int> insertClient(Map<String, dynamic> client) async {
    final db = await instance.database;
    return await db.insert('clients', client);
  }

  Future<List<Map<String, dynamic>>> getClients() async {
    final db = await instance.database;
    return await db.query('clients',
        where: "nom != ?", whereArgs: ['Client anonyme'], orderBy: 'nom');
  }

  Future<int> updateClient(int id, Map<String, dynamic> client) async {
    final db = await instance.database;
    return await db.update('clients', client, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteClient(int id) async {
    final db = await instance.database;
    return await db.delete('clients', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> insertFournisseur(Map<String, dynamic> fournisseur) async {
    final db = await instance.database;
    return await db.insert('fournisseurs', fournisseur);
  }

  Future<List<Map<String, dynamic>>> getFournisseurs() async {
    final db = await instance.database;
    return await db.query('fournisseurs', orderBy: 'nom COLLATE NOCASE');
  }

  Future<int> updateFournisseur(
      int id, Map<String, dynamic> fournisseur) async {
    final db = await instance.database;
    return await db
        .update('fournisseurs', fournisseur, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteFournisseur(int id) async {
    final db = await instance.database;
    return await db.delete('fournisseurs', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> enregistrerVente({
    required List<PanierItem> panier,
    required int clientId,
    required double total,
    required String modePaiement,
    double? montantRecu,
    double? monnaieRendue,
  }) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      final venteId = await txn.insert('ventes', {
        'client_id': clientId,
        'date_vente': DateTime.now().toIso8601String(),
        'montant_total': total,
        'mode_paiement': modePaiement,
        'statut': modePaiement == 'Crédit' ? 'En crédit' : 'Payée',
        'montant_recu': montantRecu,
        'monnaie_rendue': monnaieRendue,
      });

      for (final item in panier) {
        await txn.insert('details_vente', {
          'vente_id': venteId,
          'produit_id': item.produit['id'],
          'quantite_vendue': item.quantite,
          'prix_unitaire_vente': item.produit['prix_vente'],
        });

        await txn.rawUpdate(
            'UPDATE produits SET quantite = quantite - ? WHERE id = ?',
            [item.quantite, item.produit['id']]);
      }

      if (modePaiement == 'Crédit') {
        await txn.rawUpdate(
            'UPDATE clients SET solde_credit = solde_credit + ? WHERE id = ?',
            [total, clientId]);
      }
    });
  }

  Future<List<Map<String, dynamic>>> getHistoriqueVentes() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT V.id, V.date_vente, V.montant_total, V.mode_paiement, V.statut, V.montant_recu, V.monnaie_rendue, C.nom as nom_client
      FROM ventes V JOIN clients C ON V.client_id = C.id
      ORDER BY V.date_vente DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getDetailsPourUneVente(int venteId) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT P.nom, D.quantite_vendue, D.prix_unitaire_vente
      FROM details_vente D JOIN produits P ON D.produit_id = P.id
      WHERE D.vente_id = ?
    ''', [venteId]);
  }

  Future<void> deleteVenteEtAnnulerEffet(int venteId) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      final ventes =
          await txn.query('ventes', where: 'id = ?', whereArgs: [venteId]);
      if (ventes.isEmpty) return;
      final vente = ventes.first;
      final clientId = vente['client_id'] as int?;
      final montantTotal = vente['montant_total'] as double?;
      final modePaiement = vente['mode_paiement'] as String?;

      final detailsVente = await txn
          .query('details_vente', where: 'vente_id = ?', whereArgs: [venteId]);

      for (final detail in detailsVente) {
        final produitId = detail['produit_id'] as int;
        final quantiteVendue = detail['quantite_vendue'] as int;
        await txn.rawUpdate(
            'UPDATE produits SET quantite = quantite + ? WHERE id = ?',
            [quantiteVendue, produitId]);
      }

      if (modePaiement == 'Crédit' &&
          clientId != null &&
          montantTotal != null) {
        await txn.rawUpdate(
            'UPDATE clients SET solde_credit = solde_credit - ? WHERE id = ?',
            [montantTotal, clientId]);
      }

      await txn
          .delete('details_vente', where: 'vente_id = ?', whereArgs: [venteId]);
      await txn.delete('ventes', where: 'id = ?', whereArgs: [venteId]);
    });
  }

  Future<int> getNombreTotalProduits() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM produits');
    return (result.first['count'] as int?) ?? 0;
  }

  Future<int> getNombreProduitsEnAlerte() async {
    final db = await instance.database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM produits WHERE quantite <= seuil_alerte');
    return (result.first['count'] as int?) ?? 0;
  }

  Future<int> getVentesAujourdhui() async {
    final db = await instance.database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
        "SELECT COUNT(*) as count FROM ventes WHERE date_vente LIKE ?",
        ['%$today%']);
    return (result.first['count'] as int?) ?? 0;
  }

  Future<double> getChiffreAffairesAujourdhui() async {
    final db = await instance.database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
        "SELECT IFNULL(SUM(montant_total), 0) as total FROM ventes WHERE date_vente LIKE ?",
        ['%$today%']);
    return (result.first['total'] as num).toDouble();
  }

  Future<int> getNombreClients() async {
    final db = await instance.database;
    final result = await db.rawQuery(
        "SELECT COUNT(*) as count FROM clients WHERE nom != 'Client anonyme'");
    return (result.first['count'] as int?) ?? 0;
  }

  Future<double> getTotalCreditsEnCours() async {
    final db = await instance.database;
    final result = await db
        .rawQuery('SELECT IFNULL(SUM(solde_credit), 0) as total FROM clients');
    return (result.first['total'] as num).toDouble();
  }

  Future<Map<String, dynamic>> getStatistiquesPourPeriode(
      String dateDebut, String dateFin) async {
    final db = await instance.database;

    final chiffreAffairesResult = await db.rawQuery(
        'SELECT IFNULL(SUM(montant_total), 0) as total FROM ventes WHERE date_vente BETWEEN ? AND ?',
        [dateDebut, dateFin]);
    final chiffreAffaires =
        (chiffreAffairesResult.first['total'] as num).toDouble();

    final nombreVentesResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM ventes WHERE date_vente BETWEEN ? AND ?',
        [dateDebut, dateFin]);
    final nombreVentes = (nombreVentesResult.first['count'] as int?) ?? 0;

    final beneficesResult = await db.rawQuery('''
      SELECT IFNULL(SUM(DV.quantite_vendue * (DV.prix_unitaire_vente - P.prix_achat)), 0) as benefice
      FROM details_vente DV JOIN produits P ON DV.produit_id = P.id JOIN ventes V ON DV.vente_id = V.id
      WHERE V.date_vente BETWEEN ? AND ?
    ''', [dateDebut, dateFin]);
    final benefices = (beneficesResult.first['benefice'] as num).toDouble();

    final totalProduitsVendusResult = await db.rawQuery('''
      SELECT IFNULL(SUM(DV.quantite_vendue), 0) as total
      FROM details_vente DV JOIN ventes V ON DV.vente_id = V.id
      WHERE V.date_vente BETWEEN ? AND ?
    ''', [dateDebut, dateFin]);
    final totalProduitsVendus =
        (totalProduitsVendusResult.first['total'] as int?) ?? 0;

    return {
      'chiffreAffaires': chiffreAffaires,
      'nombreVentes': nombreVentes,
      'benefices': benefices,
      'totalProduitsVendus': totalProduitsVendus,
    };
  }

  Future<List<Map<String, dynamic>>> getEvolutionVentesPourPeriode(
      String dateDebut, String dateFin) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT SUBSTR(date_vente, 1, 10) as jour, COUNT(*) as nombre_ventes, SUM(montant_total) as total_jour
      FROM ventes WHERE date_vente BETWEEN ? AND ? GROUP BY jour ORDER BY jour ASC
    ''', [dateDebut, dateFin]);
    return result;
  }

  Future<List<Map<String, dynamic>>> getProduitsPlusVendusPourPeriode(
      String dateDebut, String dateFin) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT P.nom, P.categorie, P.unite, SUM(DV.quantite_vendue) as total_quantite, SUM(DV.quantite_vendue * DV.prix_unitaire_vente) as total_revenu
      FROM details_vente DV JOIN produits P ON DV.produit_id = P.id JOIN ventes V ON DV.vente_id = V.id
      WHERE V.date_vente BETWEEN ? AND ? GROUP BY P.id ORDER BY total_quantite DESC LIMIT 5
    ''', [dateDebut, dateFin]);
    return result;
  }

  Future close() async {
    final db = await instance.database;
    await db.close();
    _database = null;
  }
}
