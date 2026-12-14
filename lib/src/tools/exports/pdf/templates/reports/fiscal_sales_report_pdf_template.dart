import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class FiscalSalesReportPdfTemplate extends PdfTemplate {
  FiscalSalesReportPdfTemplate({
    required this.report,
    required this.issuerName,
    this.issuerTaxId,
    this.branchName,
  });

  final FiscalSalesReport report;
  final String issuerName;
  final String? issuerTaxId;
  final String? branchName;

  @override
  Future<pw.Document> buildDocument() async {
    final doc = await PdfTheme.newDocumentWithUnicodeBaseFont();
    final periodLabel =
        '${DateTimeTool.formatddMMyy(report.startDate)} al ${DateTimeTool.formatddMMyy(report.endDate)}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(20),
        header: (context) => _buildHeader(periodLabel),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 6),
          child: pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
          ),
        ),
        build: (context) => [
          _buildTable(),
          pw.SizedBox(height: 12),
          _buildSummarySection(),
        ],
      ),
    );

    return doc;
  }

  pw.Widget _buildHeader(String periodLabel) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'LIBRO DE VENTAS FISCALES — HONDURAS SAR',
                  style: const pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Emisor: ${issuerName.isEmpty ? "N/D" : issuerName}  |  RTN: ${(issuerTaxId == null || issuerTaxId!.isEmpty) ? "N/D" : issuerTaxId}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Período: $periodLabel',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Sucursal: ${branchName ?? "Todas"}  |  Moneda: ${report.currencyCode}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ],
            ),
          ],
        ),
        pw.Divider(thickness: 0.8),
        pw.SizedBox(height: 4),
      ],
    );
  }

  pw.Widget _buildTable() {
    const headers = [
      'Fecha',
      'Tipo',
      'N° Fiscal',
      'Cliente',
      'RTN',
      'Estado',
      'Exento',
      'Exon.',
      'Grav. 15%',
      'Grav. 18%',
      'ISV 15%',
      'ISV 18%',
      'Desc.',
      'Total',
    ];

    final data = report.rows.map((r) {
      return [
        DateTimeTool.formatddMMyy(r.date),
        r.isCreditNote ? '06 NC' : '01 FAC',
        r.fiscalNumber,
        r.clientName,
        r.buyerIdNumber,
        r.isInvalidated ? 'ANULADA' : 'EMITIDA',
        _fmt(r.exemptAmount),
        _fmt(r.exoneratedAmount),
        _fmt(r.taxedBase15),
        _fmt(r.taxedBase18),
        _fmt(r.isv15),
        _fmt(r.isv18),
        _fmt(r.totalDiscount),
        _fmt(r.total),
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      headerStyle: const pw.TextStyle(
        fontSize: 6.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF1E3A5F)),
      cellStyle: const pw.TextStyle(fontSize: 6.2),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3),
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.center,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.centerLeft,
        4: pw.Alignment.centerLeft,
        5: pw.Alignment.center,
        6: pw.Alignment.centerRight,
        7: pw.Alignment.centerRight,
        8: pw.Alignment.centerRight,
        9: pw.Alignment.centerRight,
        10: pw.Alignment.centerRight,
        11: pw.Alignment.centerRight,
        12: pw.Alignment.centerRight,
        13: pw.Alignment.centerRight,
      },
    );
  }

  pw.Widget _buildSummarySection() {
    final s = report.summary;
    final rows = [
      [
        'Facturas (01) [${s.invoicesIssuedCount} emit. / ${s.invoicesInvalidatedCount} anul.]',
        _fmt(s.invoicesExemptAmount),
        _fmt(s.invoicesExoneratedAmount),
        _fmt(s.invoicesTaxedBase15),
        _fmt(s.invoicesTaxedBase18),
        _fmt(s.invoicesIsv15),
        _fmt(s.invoicesIsv18),
        _fmt(s.invoicesTotalDiscount),
        _fmt(s.invoicesTotal),
      ],
      [
        'Notas de Crédito (06) [${s.creditNotesIssuedCount} emit. / ${s.creditNotesInvalidatedCount} anul.]',
        _fmt(s.creditNotesExemptAmount),
        _fmt(s.creditNotesExoneratedAmount),
        _fmt(s.creditNotesTaxedBase15),
        _fmt(s.creditNotesTaxedBase18),
        _fmt(s.creditNotesIsv15),
        _fmt(s.creditNotesIsv18),
        _fmt(s.creditNotesTotalDiscount),
        _fmt(s.creditNotesTotal),
      ],
      [
        'TOTAL NETO DEL PERÍODO',
        _fmt(s.netExemptAmount),
        _fmt(s.netExoneratedAmount),
        _fmt(s.netTaxedBase15),
        _fmt(s.netTaxedBase18),
        _fmt(s.netIsv15),
        _fmt(s.netIsv18),
        _fmt(s.netTotalDiscount),
        _fmt(s.netTotal),
      ],
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'RESUMEN DEL PERÍODO (Documentos anulados excluidos de totales financieros)',
          style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.TableHelper.fromTextArray(
          headers: const [
            'Concepto',
            'Exento',
            'Exonerado',
            'Gravado 15%',
            'Gravado 18%',
            'ISV 15%',
            'ISV 18%',
            'Descuento',
            'Total',
          ],
          data: rows,
          headerStyle: const pw.TextStyle(
            fontSize: 6.8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration:
              const pw.BoxDecoration(color: PdfColor.fromInt(0xFF2D4F7C)),
          cellStyle: const pw.TextStyle(fontSize: 6.8, fontWeight: pw.FontWeight.bold),
          cellPadding:
              const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
          cellAlignments: {
            0: pw.Alignment.centerLeft,
            1: pw.Alignment.centerRight,
            2: pw.Alignment.centerRight,
            3: pw.Alignment.centerRight,
            4: pw.Alignment.centerRight,
            5: pw.Alignment.centerRight,
            6: pw.Alignment.centerRight,
            7: pw.Alignment.centerRight,
            8: pw.Alignment.centerRight,
          },
        ),
      ],
    );
  }

  String _fmt(int cents) => NumberFormatter.formatMoney(cents, AppCurrency.hnl);
}
