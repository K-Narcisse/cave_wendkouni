// recu_vente_dialog.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'point_de_vente_page.dart'; // Pour accéder au modèle PanierItem

// Imports pour la génération PDF
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;

class RecuVenteDialog extends StatelessWidget {
  final String numeroVente;
  final DateTime dateVente;
  final List<PanierItem> panier;
  final double total;
  final String modePaiement;
  final double? montantRecu;

  const RecuVenteDialog({
    Key? key,
    required this.numeroVente,
    required this.dateVente,
    required this.panier,
    required this.total,
    required this.modePaiement,
    this.montantRecu,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
        locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm:ss');

    final double monnaieRendue = (montantRecu != null && montantRecu! > total)
        ? montantRecu! - total
        : 0.0;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      titlePadding: const EdgeInsets.all(0),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      title: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 16, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.receipt_long_outlined, color: Colors.black54),
                SizedBox(width: 12),
                Text("Reçu de vente",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
              splashRadius: 20,
            ),
          ],
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Column(
                children: [
                  Text("CAVE MAQUIS WEND-KOUNI",
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  Text("Gestion de cave professionnelle",
                      style: TextStyle(color: Colors.grey, fontSize: 14)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildInfoRow("N° de vente:", numeroVente),
            const SizedBox(height: 4),
            _buildInfoRow("Date:", dateFormatter.format(dateVente)),
            const Divider(height: 32, thickness: 1),
            ...panier.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(
                              "${item.produit['nom']} × ${item.quantite}")),
                      Text(currencyFormatter.format(
                          (item.produit['prix_vente'] ?? 0) * item.quantite)),
                    ],
                  ),
                )),
            const Divider(height: 32, thickness: 1),
            _buildInfoRow("Total à payer:", currencyFormatter.format(total),
                isTotal: true),
            const SizedBox(height: 16),
            if (modePaiement == 'Espèces' &&
                montantRecu != null &&
                montantRecu! > 0) ...[
              _buildInfoRow(
                  "Montant reçu:", currencyFormatter.format(montantRecu!)),
              const SizedBox(height: 4),
              _buildInfoRow(
                "Monnaie rendue:",
                currencyFormatter.format(monnaieRendue),
              ),
              const SizedBox(height: 16),
            ],
            _buildInfoRow("Mode de paiement:", modePaiement),
            const SizedBox(height: 4),
            _buildInfoRow(
              "Statut:",
              modePaiement == 'Crédit' ? 'En crédit' : 'Payé',
              valueColor: modePaiement == 'Crédit'
                  ? Colors.orange.shade700
                  : Colors.green.shade600,
            ),
            const SizedBox(height: 24),
            const Center(
              child: Column(
                children: [
                  Text("Merci pour votre visite!",
                      style: TextStyle(color: Colors.grey)),
                  Text("À bientôt", style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      actions: [
        Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.print_outlined),
                label: const Text("Imprimer / PDF"),
                onPressed: () => _imprimerRecu(context, monnaieRendue),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey.shade200,
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00897B),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text("Fermer"),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ✅✅✅ FONCTION CORRIGÉE POUR L'OVERFLOW ✅✅✅
  Widget _buildInfoRow(String label, String value,
      {Color? valueColor, bool isTotal = false}) {
    final style = TextStyle(
      fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
      fontSize: isTotal ? 18 : 15,
      color: isTotal ? const Color(0xFF00897B) : valueColor,
    );
    final labelStyle = TextStyle(
        fontSize: 15,
        color: isTotal ? Colors.black87 : Colors.black54,
        fontWeight: isTotal ? FontWeight.bold : FontWeight.normal);

    // EXPLICATION DE LA CORRECTION :
    // On utilise un Row pour aligner le label et la valeur.
    // La valeur (le grand nombre) est enveloppée dans un widget Expanded.
    //
    // Le widget Expanded dit au Text "prends toute la place restante sur la ligne,
    // et si tu es trop long pour cette place, passe automatiquement à la ligne
    // au lieu de déborder et de créer une erreur d'overflow".
    //
    // `textAlign: TextAlign.right` garantit que même si le nombre prend plusieurs
    // lignes, il restera bien aligné sur le bord droit du dialogue.

    return Row(
      crossAxisAlignment: CrossAxisAlignment
          .start, // Aligne les textes en haut en cas de multiligne
      children: [
        Text(label, style: labelStyle),
        const SizedBox(width: 16), // Espace de sécurité
        Expanded(
          child: Text(
            value,
            style: style,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Future<void> _imprimerRecu(BuildContext context, double monnaieRendue) async {
    final doc = pw.Document();
    final currencyFormatter = NumberFormat.currency(
        locale: 'fr_FR', symbol: 'FCFA', decimalDigits: 0);
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm:ss');

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a6, // Format ticket de caisse
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Column(children: [
                  pw.Text("CAVE MAQUIS WEND-KOUNI",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: 16)),
                  pw.Text("Gestion de cave professionnelle",
                      style: const pw.TextStyle(
                          color: PdfColors.grey, fontSize: 10)),
                ]),
              ),
              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("N° de vente:"),
                  pw.Text(numeroVente,
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Date:"),
                  pw.Text(dateFormatter.format(dateVente),
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Divider(height: 24, thickness: 1),
              // Liste des produits
              pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(2),
                },
                children: panier.map((item) {
                  return pw.TableRow(children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 6),
                      child:
                          pw.Text("${item.produit['nom']} × ${item.quantite}"),
                    ),
                    pw.Text(
                      currencyFormatter.format(
                          (item.produit['prix_vente'] ?? 0) * item.quantite),
                      textAlign: pw.TextAlign.right,
                    ),
                  ]);
                }).toList(),
              ),
              pw.Divider(height: 24, thickness: 1),

              // --- SECTION TOTAL ET PAIEMENT POUR PDF ---
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Total à payer:",
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold, fontSize: 16)),
                  pw.Text(
                    currencyFormatter.format(total),
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 16,
                        color: PdfColor.fromHex('#00897B')),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              if (modePaiement == 'Espèces' &&
                  montantRecu != null &&
                  montantRecu! > 0) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("Montant reçu:"),
                    pw.Text(currencyFormatter.format(montantRecu!),
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("Monnaie rendue:"),
                    pw.Text(currencyFormatter.format(monnaieRendue),
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                pw.SizedBox(height: 12),
              ],

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Mode de paiement:"),
                  pw.Text(modePaiement,
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Row(
                children: [
                  pw.Text("Statut:"),
                  pw.Spacer(),
                  pw.Text(
                    modePaiement == 'Crédit' ? 'En crédit' : 'Payé',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: modePaiement == 'Crédit'
                          ? PdfColors.orange
                          : PdfColors.green,
                    ),
                  ),
                ],
              ),
              pw.Spacer(),
              pw.Center(
                child: pw.Column(children: [
                  pw.Text("Merci pour votre visite!",
                      style: const pw.TextStyle(color: PdfColors.grey)),
                  pw.Text("À bientôt",
                      style: const pw.TextStyle(color: PdfColors.grey)),
                ]),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => doc.save());
  }
}
