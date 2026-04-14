import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../domain/entities.dart';
import '../../presentation/providers/order_provider.dart';


class PdfGenerator {
  PdfGenerator._();

  /// Generates and opens the share/print dialog for a product detail PDF.
  static Future<void> generateProductPDF({
    required Product product,
    required List<BOMItem> bom,
    required List<RoutingStep> routing,
  }) async {
    final Uint8List pdfBytes = await _buildPdf(product, bom, routing);
    await Printing.layoutPdf(
      onLayout: (_) async => pdfBytes,
      name: 'Fiche_${product.code}.pdf',
    );
  }

  /// Generates and opens the print/share dialog for an order (commande) PDF.
  static Future<void> generateOrderPDF({required CmdEntry order}) async {
    final Uint8List pdfBytes = await _buildOrderPdf(order);
    await Printing.layoutPdf(
      onLayout: (_) async => pdfBytes,
      name: 'Commande_${order.cmd}.pdf',
    );
  }

  static Future<Uint8List> _buildOrderPdf(CmdEntry order) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        header: (context) => _buildOrderHeader(order, fontBold),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildOrderInfoSection(order),
          pw.SizedBox(height: 16),
          if (order.prix > 0) ...[
            _buildOrderFinancialSection(order),
            pw.SizedBox(height: 16),
          ],
          _buildOrderStatusSection(order),
          pw.SizedBox(height: 16),
          _buildOrderTimelineSection(order),
        ],
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'S4TRACK — Fiche Commande — Export confidentiel',
              style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${context.pageNumber} / ${context.pagesCount}',
              style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildOrderHeader(CmdEntry order, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.blue800, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('S4TRACK',
                  style: pw.TextStyle(
                      font: bold, fontSize: 17, color: PdfColors.blue800)),
              pw.Text('Fiche Commande',
                  style: const pw.TextStyle(fontSize: 13, color: PdfColors.grey600)),
            ],
          ),
          pw.Text('CMD: ${order.cmd}',
              style: pw.TextStyle(font: bold, fontSize: 19, color: PdfColors.blue800)),
        ],
      ),
    );
  }

  static pw.Widget _buildOrderInfoSection(CmdEntry order) {
    return _buildSection(
      title: 'Informations Générales',
      child: pw.Table(
        columnWidths: {
          0: const pw.FlexColumnWidth(1),
          1: const pw.FlexColumnWidth(2),
        },
        children: [
          _tableRow('Numéro de commande', order.cmd),
          _tableRow('Client', order.client),
          _tableRow('Modèle', order.modele.isEmpty ? '—' : order.modele),
          _tableRow('Type de commande', order.typeCmd.isEmpty ? '—' : order.typeCmd),
          _tableRow('Quantité', order.qte > 0 ? '${order.qte} pièces' : '—'),
        ],
      ),
    );
  }

  static pw.Widget _buildOrderFinancialSection(CmdEntry order) {
    final total = order.prix * order.qte;
    return _buildSection(
      title: 'Données Financières',
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300),
        columnWidths: {
          0: const pw.FlexColumnWidth(2),
          1: const pw.FlexColumnWidth(1),
          2: const pw.FlexColumnWidth(1),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.blue50),
            children: [
              _cell('Poste', header: true),
              _cell('Valeur', header: true),
              _cell('Devise', header: true),
            ],
          ),
          pw.TableRow(children: [
            _cell('Prix unitaire'),
            _cell(order.prix.toStringAsFixed(2)),
            _cell(order.devise),
          ]),
          pw.TableRow(children: [
            _cell('Quantité'),
            _cell(order.qte.toString()),
            _cell('pcs'),
          ]),
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey100),
            children: [
              _cell('VALEUR TOTALE', header: true),
              _cell(total.toStringAsFixed(2), header: true),
              _cell(order.devise, header: true),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildOrderStatusSection(CmdEntry order) {
    return _buildSection(
      title: 'Statut & Suivi',
      child: pw.Table(
        columnWidths: {
          0: const pw.FlexColumnWidth(1),
          1: const pw.FlexColumnWidth(2),
        },
        children: [
          _tableRow('Statut', 'En cours'),
          _tableRow('Priorité', 'Normal'),
          _tableRow('Statut livraison', 'Planifié'),
          _tableRow('Date livraison', '—'),
          _tableRow('Qualité', 'Conforme'),
        ],
      ),
    );
  }

  static pw.Widget _buildOrderTimelineSection(CmdEntry order) {
    return _buildSection(
      title: 'Étapes du cycle de vie',
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _timelineRow('Commande créée', 'Reçue et enregistrée'),
          _timelineRow('Commande validée', 'Quantité confirmée : ${order.qte}'),
          _timelineRow('Lancement production', 'Ordre de fabrication lancé'),
          _timelineRow('Contrôle qualité', 'Inspection planifiée'),
          if (order.prix > 0)
            _timelineRow('Facturation',
                'Montant : ${(order.prix * order.qte).toStringAsFixed(2)} ${order.devise}'),
          _timelineRow('Expédition', 'Livraison vers ${order.client}'),
        ],
      ),
    );
  }

  static pw.Widget _timelineRow(String step, String detail) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 8,
            height: 8,
            margin: const pw.EdgeInsets.only(top: 3, right: 10),
            decoration: const pw.BoxDecoration(
              color: PdfColors.blue800,
              shape: pw.BoxShape.circle,
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(step,
                    style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.Text(detail,
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600)),
              ],
            ),
          ),
        ],
      ),
    );
  }



  static Future<Uint8List> _buildPdf(
    Product product,
    List<BOMItem> bom,
    List<RoutingStep> routing,
  ) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        header: (context) => _buildHeader(product, fontBold),
        build: (context) => [
          pw.SizedBox(height: 16),
          _buildInfoSection(product),
          pw.SizedBox(height: 16),
          if (product.costAnalysis != null) ...[
            _buildCostSection(product.costAnalysis!),
            pw.SizedBox(height: 16),
          ],
          if (bom.isNotEmpty) ...[
            _buildBOMSection(bom),
            pw.SizedBox(height: 16),
          ],
          if (routing.isNotEmpty) _buildRoutingSection(routing),
        ],
        footer: (context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Textile Pro Trace — Export confidentiel',
              style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${context.pageNumber} / ${context.pagesCount}',
              style: pw.TextStyle(font: font, fontSize: 11, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  // ── Header ───────────────────────────────────────────────────────────────
  static pw.Widget _buildHeader(Product product, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.green800, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('TEXTILE PRO TRACE',
                  style: pw.TextStyle(
                      font: bold, fontSize: 17, color: PdfColors.green800)),
              pw.Text('Fiche Produit',
                  style: const pw.TextStyle(fontSize: 13, color: PdfColors.grey600)),
            ],
          ),
          pw.Text(product.code,
              style: pw.TextStyle(font: bold, fontSize: 20, color: PdfColors.green800)),
        ],
      ),
    );
  }

  // ── Informations générales ────────────────────────────────────────────────
  static pw.Widget _buildInfoSection(Product product) {
    return _buildSection(
      title: 'Informations Générales',
      child: pw.Table(
        columnWidths: {
          0: const pw.FlexColumnWidth(1),
          1: const pw.FlexColumnWidth(2),
        },
        children: [
          _tableRow('Description', product.description),
          _tableRow('Code SAP', product.sapCode),
          _tableRow('Catégorie', product.category),
          _tableRow('Phase', product.phase),
          _tableRow('Statut', product.status),
        ],
      ),
    );
  }

  // ── Analyse des coûts ────────────────────────────────────────────────────
  static pw.Widget _buildCostSection(CostAnalysis ca) {
    return _buildSection(
      title: 'Analyse des Coûts (Théorique vs Réel)',
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300),
        columnWidths: {
          0: const pw.FlexColumnWidth(2),
          1: const pw.FlexColumnWidth(1),
          2: const pw.FlexColumnWidth(1),
          3: const pw.FlexColumnWidth(1),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.green50),
            children: [
              _cell('Poste', header: true),
              _cell('Théorique', header: true),
              _cell('Réel', header: true),
              _cell('Écart', header: true),
            ],
          ),
          pw.TableRow(children: [
            _cell('Matière première'),
            _cell('${ca.theoreticalMaterialCost.toStringAsFixed(2)} €'),
            _cell('${ca.realMaterialCost.toStringAsFixed(2)} €'),
            _cell('${(ca.realMaterialCost - ca.theoreticalMaterialCost).toStringAsFixed(2)} €',
                color: (ca.realMaterialCost - ca.theoreticalMaterialCost) > 0
                    ? PdfColors.red700
                    : PdfColors.green700),
          ]),
          pw.TableRow(children: [
            _cell('Main d\'œuvre'),
            _cell('${ca.theoreticalLaborCost.toStringAsFixed(2)} €'),
            _cell('${ca.realLaborCost.toStringAsFixed(2)} €'),
            _cell('${(ca.realLaborCost - ca.theoreticalLaborCost).toStringAsFixed(2)} €',
                color: (ca.realLaborCost - ca.theoreticalLaborCost) > 0
                    ? PdfColors.red700
                    : PdfColors.green700),
          ]),
          pw.TableRow(children: [
            _cell('Frais généraux'),
            _cell('${ca.theoreticalOverheadCost.toStringAsFixed(2)} €'),
            _cell('${ca.realOverheadCost.toStringAsFixed(2)} €'),
            _cell('${(ca.realOverheadCost - ca.theoreticalOverheadCost).toStringAsFixed(2)} €',
                color: (ca.realOverheadCost - ca.theoreticalOverheadCost) > 0
                    ? PdfColors.red700
                    : PdfColors.green700),
          ]),
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey100),
            children: [
              _cell('TOTAL', header: true),
              _cell('${ca.totalTheoreticalCost.toStringAsFixed(2)} €', header: true),
              _cell('${ca.totalRealCost.toStringAsFixed(2)} €', header: true),
              _cell('${ca.variance.toStringAsFixed(2)} €',
                  header: true,
                  color: ca.variance > 0 ? PdfColors.red700 : PdfColors.green700),
            ],
          ),
        ],
      ),
    );
  }

  // ── BOM ──────────────────────────────────────────────────────────────────
  static pw.Widget _buildBOMSection(List<BOMItem> bom) {
    return _buildSection(
      title: 'Nomenclature (BOM)',
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300),
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.green50),
            children: [
              _cell('Code', header: true),
              _cell('Qté', header: true),
              _cell('Unité', header: true),
              _cell('Coût unit.', header: true),
              _cell('Total', header: true),
            ],
          ),
          ...bom.map((item) => pw.TableRow(children: [
                _cell(item.componentCode),
                _cell(item.quantity.toString()),
                _cell(item.unit),
                _cell('${item.theoreticalCost.toStringAsFixed(2)} €'),
                _cell('${item.totalCost.toStringAsFixed(2)} €'),
              ])),
        ],
      ),
    );
  }

  // ── Gammes ────────────────────────────────────────────────────────────────
  static pw.Widget _buildRoutingSection(List<RoutingStep> routing) {
    return _buildSection(
      title: 'Gammes de Fabrication',
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300),
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.green50),
            children: [
              _cell('#', header: true),
              _cell('Opération', header: true),
              _cell('Poste', header: true),
              _cell('Temps (min)', header: true),
              _cell('Coût MO', header: true),
            ],
          ),
          ...routing.asMap().entries.map((e) => pw.TableRow(children: [
                _cell('${e.key + 1}'),
                _cell(e.value.description),
                _cell(e.value.workCenter),
                _cell('${e.value.theoreticalTime}'),
                _cell('${e.value.cost.toStringAsFixed(2)} €'),
              ])),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  static pw.Widget _buildSection({
    required String title,
    required pw.Widget child,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          decoration: const pw.BoxDecoration(color: PdfColors.green800),
          child: pw.Text(title,
              style: pw.TextStyle(
                  fontSize: 13,
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold)),
        ),
        pw.SizedBox(height: 6),
        child,
      ],
    );
  }

  static pw.TableRow _tableRow(String label, String value) {
    return pw.TableRow(children: [
      pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(label,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
      ),
      pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(value, style: const pw.TextStyle(fontSize: 12)),
      ),
    ]);
  }

  static pw.Widget _cell(String text,
      {bool header = false, PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }
}
