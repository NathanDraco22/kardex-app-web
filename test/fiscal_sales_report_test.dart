import 'package:excel_plus/excel_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/exports/excel/fiscal_sales_report_excel_exporter.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('FiscalSalesReport', () {
    test('parsea correctamente filas y resumen desde JSON', () {
      final json = <String, dynamic>{
        'startDate': DateTime(2026, 12, 1).millisecondsSinceEpoch,
        'endDate': DateTime(2026, 12, 31).millisecondsSinceEpoch,
        'branchId': 'branch-1',
        'includeInvalidated': true,
        'currencyCode': 'HNL',
        'rows': [
          {
            'id': 'inv-001',
            'date': DateTime(2026, 12, 5).millisecondsSinceEpoch,
            'documentType': '01',
            'fiscalNumber': '000-001-01-00000001',
            'cai': 'ABC123-DEF456',
            'clientName': 'Cliente Uno S.A.',
            'buyerIdNumber': '08011990123456',
            'status': 'issued',
            'exemptAmount': 10000,
            'exoneratedAmount': 2500,
            'zeroRatedAmount': 1500,
            'taxedBase15': 100000,
            'taxedBase18': 0,
            'isv15': 15000,
            'isv18': 0,
            'totalDiscount': 5000,
            'total': 129000,
          },
          {
            'id': 'cn-001',
            'date': DateTime(2026, 12, 6).millisecondsSinceEpoch,
            'documentType': '06',
            'fiscalNumber': '000-001-06-00000001',
            'cai': 'NC123-DEF456',
            'clientName': 'Cliente Uno S.A.',
            'buyerIdNumber': '08011990123456',
            'status': 'issued',
            'sourceInvoiceFiscalNumber': '000-001-01-00000001',
            'exemptAmount': 2000,
            'exoneratedAmount': 500,
            'zeroRatedAmount': 300,
            'taxedBase15': 20000,
            'isv15': 3000,
            'totalDiscount': 1000,
            'total': 25800,
          },
          {
            'id': 'inv-002',
            'date': DateTime(2026, 12, 7).millisecondsSinceEpoch,
            'documentType': '01',
            'fiscalNumber': '000-001-01-00000002',
            'cai': 'ABC123-DEF456',
            'clientName': 'CONSUMIDOR FINAL',
            'buyerIdNumber': '',
            'status': 'invalidated',
            'taxedBase15': 50000,
            'isv15': 7500,
            'total': 57500,
          },
        ],
        'summary': {
          'invoicesIssuedCount': 1,
          'invoicesInvalidatedCount': 1,
          'creditNotesIssuedCount': 1,
          'creditNotesInvalidatedCount': 0,
          'invoicesExempt': 10000,
          'invoicesExonerated': 2500,
          'invoicesZeroRated': 1500,
          'invoicesTaxedBase15': 100000,
          'invoicesIsv15': 15000,
          'invoicesDiscount': 5000,
          'invoicesTotal': 129000,
          'creditNotesExempt': 2000,
          'creditNotesExonerated': 500,
          'creditNotesZeroRated': 300,
          'creditNotesTaxedBase15': 20000,
          'creditNotesIsv15': 3000,
          'creditNotesDiscount': 1000,
          'creditNotesTotal': 25800,
          'netExempt': 8000,
          'netExonerated': 2000,
          'netZeroRated': 1200,
          'netTaxedBase15': 80000,
          'netIsv15': 12000,
          'netDiscount': 4000,
          'netTotal': 103200,
        },
      };

      final report = FiscalSalesReport.fromJson(json);

      expect(report.currencyCode, 'HNL');
      expect(report.branchId, 'branch-1');
      expect(report.rows.length, 3);
      expect(report.rows[0].documentId, 'inv-001');
      expect(report.rows[0].isInvoice, isTrue);
      expect(report.rows[0].isInvalidated, isFalse);
      expect(report.rows[1].documentId, 'cn-001');
      expect(report.rows[1].isCreditNote, isTrue);
      expect(report.rows[1].sourceInvoiceFiscalNumber, '000-001-01-00000001');
      expect(report.rows[2].documentId, 'inv-002');
      expect(report.rows[2].isInvalidated, isTrue);
      expect(report.summary.invoicesExemptAmount, 10000);
      expect(report.summary.invoicesExoneratedAmount, 2500);
      expect(report.summary.invoicesZeroRatedAmount, 1500);
      expect(report.summary.invoicesTotalDiscount, 5000);
      expect(report.summary.creditNotesExemptAmount, 2000);
      expect(report.summary.creditNotesExoneratedAmount, 500);
      expect(report.summary.creditNotesZeroRatedAmount, 300);
      expect(report.summary.creditNotesTotalDiscount, 1000);
      expect(report.summary.netExemptAmount, 8000);
      expect(report.summary.netExoneratedAmount, 2000);
      expect(report.summary.netZeroRatedAmount, 1200);
      expect(report.summary.netTotalDiscount, 4000);
      expect(report.summary.netTaxedSales, 80000);
      expect(report.summary.netIsv15, 12000);
      expect(report.summary.netTotal, 103200);

      final bytes = FiscalSalesReportExcelExporter.buildBytes(
        report: report,
        issuerName: 'Comercial Ejemplo S. de R.L.',
        issuerTaxId: '08019012345678',
        branchName: 'Sucursal Principal',
      );
      final decoded = Excel.decodeBytes(bytes);
      final sheet = decoded.tables[FiscalSalesReportExcelExporter.sheetName]!;
      final netRow = sheet.rows.last;
      double cellNum(Data? cell) {
        final v = cell?.value;
        if (v is DoubleCellValue) return v.value;
        if (v is IntCellValue) return v.value.toDouble();
        throw StateError('Celda numérica esperada, recibido: $v');
      }

      expect(cellNum(netRow[8]), 80.0); // Exento neto
      expect(cellNum(netRow[9]), 20.0); // Exonerado neto
      expect(cellNum(netRow[10]), 12.0); // Tasa cero neto
      expect(cellNum(netRow[15]), 40.0); // Descuento neto
      expect(cellNum(netRow[16]), 1032.0); // Total neto
    });

    test('genera bytes .xlsx válidos con hoja Libro de Ventas SAR y filas', () {
      final report = FiscalSalesReport(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        rows: [
          FiscalSalesReportRow(
            date: DateTime(2026, 12, 5),
            documentType: '01',
            fiscalNumber: '000-001-01-00000001',
            cai: 'CAI-001',
            clientName: 'Cliente Prueba',
            buyerIdNumber: '08011990123456',
            status: 'issued',
            taxedBase15: 100000,
            isv15: 15000,
            total: 115000,
          ),
          FiscalSalesReportRow(
            date: DateTime(2026, 12, 6),
            documentType: '06',
            fiscalNumber: '000-001-06-00000001',
            cai: 'CAI-NC-001',
            clientName: 'Cliente Prueba',
            buyerIdNumber: '08011990123456',
            status: 'issued',
            sourceInvoiceFiscalNumber: '000-001-01-00000001',
            taxedBase15: 20000,
            isv15: 3000,
            total: 23000,
          ),
        ],
        summary: const FiscalSalesReportSummary(
          invoicesIssuedCount: 1,
          creditNotesIssuedCount: 1,
          invoicesTaxedBase15: 100000,
          invoicesIsv15: 15000,
          invoicesTotal: 115000,
          creditNotesTaxedBase15: 20000,
          creditNotesIsv15: 3000,
          creditNotesTotal: 23000,
          netTaxedBase15: 80000,
          netIsv15: 12000,
          netTotal: 92000,
        ),
      );

      final bytes = FiscalSalesReportExcelExporter.buildBytes(
        report: report,
        issuerName: 'Comercial Ejemplo S. de R.L.',
        issuerTaxId: '08019012345678',
        branchName: 'Sucursal Principal',
      );

      expect(bytes, isNotEmpty);

      final decoded = Excel.decodeBytes(bytes);
      expect(
        decoded.tables.containsKey(FiscalSalesReportExcelExporter.sheetName),
        isTrue,
      );
      final sheet = decoded.tables[FiscalSalesReportExcelExporter.sheetName]!;
      // 4 filas de encabezado + 1 fila headers + 2 filas datos + 1 separador + 3 filas resumen = 11 filas
      expect(sheet.rows.length, greaterThanOrEqualTo(10));
    });
  });
}
