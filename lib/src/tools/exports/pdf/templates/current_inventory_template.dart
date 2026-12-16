import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class CurrentInventoryTemplate implements PdfTemplate {
  final String title;
  final String branchName;
  final List<InventoryInDb> items;
  final int total;
  final bool showWholesaleUnits;

  CurrentInventoryTemplate({
    required this.title,
    required this.branchName,
    required this.items,
    required this.total,
    this.showWholesaleUnits = false,
  });

  @override
  Future<pw.Document> buildDocument() async {
    final doc = await PdfTheme.newDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildHeader(),
            pw.SizedBox(height: 20),
            _buildTableSection(),
            pw.Divider(color: PdfColors.grey400),
            _buildTotals(),
          ];
        },
      ),
    );

    return doc;
  }

  pw.Widget _buildHeader() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(
          title,
          style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            border: pw.Border.all(color: PdfColors.grey300),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                "Sucursal: $branchName",
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
              ),
              pw.Text(
                "Generado el: ${DateTimeTool.formatddMMyyEs(DateTime.now())} ${DateTimeTool.formatHHmm(DateTime.now())}",
                style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildTableSection() {
    if (items.isEmpty) {
      return pw.Center(
        child: pw.Text("No hay resultados para mostrar."),
      );
    }

    return pw.Column(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 8),
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Text("Producto", style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  "Stock",
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  "Costo Promedio",
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  "Total",
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        ...List.generate(items.length, (index) {
          final item = items[index];
          final product = item.product;
          final isOdd = index % 2 != 0;

          return pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            color: isOdd ? PdfColors.white : PdfColors.grey100,
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(product.name, style: const pw.TextStyle(fontSize: 10)),
                      pw.Row(
                        children: [
                          pw.Text(
                            product.code ?? "--",
                            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                          ),
                          pw.SizedBox(width: 4),
                          pw.Text(product.brandName, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                          pw.SizedBox(width: 4),
                          pw.Text(product.defaultUnitName, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: _buildStockCell(item, product),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(
                      UnitConversionTool.toDisplayPriceOrCost(
                        item.averageCost,
                        product.defaultUnitFactor,
                        priceUnitFactor: product.priceUnitFactor,
                      ),
                    ),
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(item.total),
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  pw.Widget _buildStockCell(InventoryInDb item, InventoryProduct product) {
    if (showWholesaleUnits) {
      final breakdown = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: item.currentStock,
        baseUnitName: product.unitName,
        wholesaleUnitName: product.wholesaleUnitName,
        wholesaleUnitFactor: product.wholesaleUnitFactor,
        standardUnitName: product.defaultUnitName,
        standardUnitFactor: product.defaultUnitFactor,
      );
      if (breakdown.hasBreakdown) {
        final subtitle = breakdown.totalBaseText;
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              breakdown.primaryText,
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
            if (subtitle != null)
              pw.Text(
                subtitle,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
              ),
          ],
        );
      }
    }

    return pw.Text(
      NumberFormatter.formatDisplayStock(
        item.currentStock,
        product.defaultUnitFactor,
        selectedUnitName: product.defaultUnitName,
        standardUnitName: product.defaultUnitName,
        standardUnitFactor: product.defaultUnitFactor,
      ),
      textAlign: pw.TextAlign.center,
      style: const pw.TextStyle(fontSize: 10),
    );
  }

  pw.Widget _buildTotals() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.all(4),
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  "Total en Inventario:",
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(total),
                    style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
