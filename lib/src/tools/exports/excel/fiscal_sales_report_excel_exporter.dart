import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart';
import 'package:file_saver/file_saver.dart';
import 'package:kardex_app_front/src/tools/exports/file_save_helper.dart';
import 'package:kardex_business/kardex_business.dart';

class FiscalSalesReportExcelExporter {
  static const String sheetName = 'Libro de Ventas SAR';

  static Uint8List buildBytes({
    required FiscalSalesReport report,
    required String issuerName,
    String? issuerTaxId,
    String? branchName,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != sheetName) {
      excel.rename(defaultSheet, sheetName);
    }
    final sheet = excel[sheetName];

    final headerStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#1E3A5F'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      horizontalAlign: HorizontalAlign.Center,
    );
    final summaryStyle = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#E8EEF5'),
    );
    final titleStyle = CellStyle(bold: true, fontSize: 13);
    final subtitleStyle = CellStyle(bold: true, fontSize: 10);

    // Encabezado del emisor y período
    sheet.appendRow([TextCellValue('LIBRO DE VENTAS FISCALES — HONDURAS SAR')]);
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).cellStyle =
        titleStyle;

    sheet.appendRow([
      TextCellValue('Emisor:'),
      TextCellValue(issuerName.isEmpty ? 'N/D' : issuerName),
      TextCellValue('RTN:'),
      TextCellValue(
        (issuerTaxId == null || issuerTaxId.isEmpty) ? 'N/D' : issuerTaxId,
      ),
    ]);
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1)).cellStyle =
        subtitleStyle;
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 1)).cellStyle =
        subtitleStyle;

    final periodLabel =
        '${DateTimeTool.formatddMMyy(report.startDate)} al ${DateTimeTool.formatddMMyy(report.endDate)}';
    sheet.appendRow([
      TextCellValue('Período:'),
      TextCellValue(periodLabel),
      TextCellValue('Sucursal:'),
      TextCellValue(branchName ?? 'Todas las sucursales'),
      TextCellValue('Moneda:'),
      TextCellValue(report.currencyCode),
    ]);
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 2)).cellStyle =
        subtitleStyle;
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 2)).cellStyle =
        subtitleStyle;
    sheet.cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: 2)).cellStyle =
        subtitleStyle;

    sheet.appendRow([]);

    // Encabezados de tabla (fila índice 4)
    const headers = [
      'Fecha',
      'Tipo',
      'N° Fiscal',
      'CAI',
      'Cliente',
      'RTN',
      'Estado',
      'Factura Origen',
      'Exento',
      'Exonerado',
      'Tasa Cero',
      'Gravado 15%',
      'Gravado 18%',
      'ISV 15%',
      'ISV 18%',
      'Descuento',
      'Total',
    ];
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
    for (var col = 0; col < headers.length; col++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 4))
          .cellStyle = headerStyle;
    }

    // Filas de documentos
    for (final row in report.rows) {
      sheet.appendRow([
        TextCellValue(DateTimeTool.formatddMMyy(row.date)),
        TextCellValue(row.isCreditNote ? '06 - NC' : '01 - Factura'),
        TextCellValue(row.fiscalNumber),
        TextCellValue(row.cai),
        TextCellValue(row.clientName),
        TextCellValue(row.buyerIdNumber),
        TextCellValue(row.isInvalidated ? 'ANULADA' : 'EMITIDA'),
        TextCellValue(row.sourceInvoiceFiscalNumber ?? ''),
        DoubleCellValue(_centsToAmount(row.exemptAmount)),
        DoubleCellValue(_centsToAmount(row.exoneratedAmount)),
        DoubleCellValue(_centsToAmount(row.zeroRatedAmount)),
        DoubleCellValue(_centsToAmount(row.taxedBase15)),
        DoubleCellValue(_centsToAmount(row.taxedBase18)),
        DoubleCellValue(_centsToAmount(row.isv15)),
        DoubleCellValue(_centsToAmount(row.isv18)),
        DoubleCellValue(_centsToAmount(row.totalDiscount)),
        DoubleCellValue(_centsToAmount(row.total)),
      ]);
    }

    sheet.appendRow([]);

    // Filas de resumen
    final s = report.summary;
    void appendSummaryRow(
      String label,
      int exempt,
      int exonerated,
      int zeroRated,
      int taxed15,
      int taxed18,
      int isv15,
      int isv18,
      int discount,
      int total,
    ) {
      final rowIdx = sheet.maxRows;
      sheet.appendRow([
        TextCellValue(label),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        DoubleCellValue(_centsToAmount(exempt)),
        DoubleCellValue(_centsToAmount(exonerated)),
        DoubleCellValue(_centsToAmount(zeroRated)),
        DoubleCellValue(_centsToAmount(taxed15)),
        DoubleCellValue(_centsToAmount(taxed18)),
        DoubleCellValue(_centsToAmount(isv15)),
        DoubleCellValue(_centsToAmount(isv18)),
        DoubleCellValue(_centsToAmount(discount)),
        DoubleCellValue(_centsToAmount(total)),
      ]);
      for (var col = 0; col < headers.length; col++) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIdx))
            .cellStyle = summaryStyle;
      }
    }

    appendSummaryRow(
      'TOTAL FACTURAS (01) [${s.invoicesIssuedCount} emitidas / ${s.invoicesInvalidatedCount} anuladas]',
      s.invoicesExemptAmount,
      s.invoicesExoneratedAmount,
      s.invoicesZeroRatedAmount,
      s.invoicesTaxedBase15,
      s.invoicesTaxedBase18,
      s.invoicesIsv15,
      s.invoicesIsv18,
      s.invoicesTotalDiscount,
      s.invoicesTotal,
    );
    appendSummaryRow(
      'TOTAL NOTAS DE CRÉDITO (06) [${s.creditNotesIssuedCount} emitidas / ${s.creditNotesInvalidatedCount} anuladas]',
      s.creditNotesExemptAmount,
      s.creditNotesExoneratedAmount,
      s.creditNotesZeroRatedAmount,
      s.creditNotesTaxedBase15,
      s.creditNotesTaxedBase18,
      s.creditNotesIsv15,
      s.creditNotesIsv18,
      s.creditNotesTotalDiscount,
      s.creditNotesTotal,
    );
    appendSummaryRow(
      'TOTAL NETO DEL PERÍODO (Facturas - NC)',
      s.netExemptAmount,
      s.netExoneratedAmount,
      s.netZeroRatedAmount,
      s.netTaxedBase15,
      s.netTaxedBase18,
      s.netIsv15,
      s.netIsv18,
      s.netTotalDiscount,
      s.netTotal,
    );

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('No se pudo codificar el archivo Excel.');
    }
    return Uint8List.fromList(bytes);
  }

  static Future<String?> exportAndSave({
    required FiscalSalesReport report,
    required String issuerName,
    String? issuerTaxId,
    String? branchName,
  }) async {
    final bytes = buildBytes(
      report: report,
      issuerName: issuerName,
      issuerTaxId: issuerTaxId,
      branchName: branchName,
    );
    final startStr = DateTimeTool.formatyyyyMMdd(report.startDate);
    final endStr = DateTimeTool.formatyyyyMMdd(report.endDate);
    final baseName = 'libro_ventas_sar_${startStr}_$endStr';

    return FileSaveHelper.saveBytes(
      baseName: baseName,
      bytes: bytes,
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
      dialogTitle: 'Guardar Libro de Ventas SAR (.xlsx)',
    );
  }

  static double _centsToAmount(int cents) =>
      double.parse((cents / 100.0).toStringAsFixed(2));
}
