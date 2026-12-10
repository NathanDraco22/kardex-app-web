import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/pending_invoices_statement_printer.dart';
import 'package:kardex_business/kardex_business.dart';

ClientInDb _client() {
  return ClientInDb(
    id: 'client-1',
    name: 'Cliente Demo',
    group: 'General',
    cardId: '0801-1990-00001',
    createdAt: DateTime(2026, 12, 1),
  );
}

BranchInDb _branch() {
  return BranchInDb(
    id: 'branch-1',
    name: 'Sucursal Central',
    idCard: 'J0310000000001',
    address: 'Av. Principal',
    email: 'sucursal@example.com',
    phone: '8888-8888',
    isCommerce: true,
    createdAt: DateTime(2026, 1, 1),
  );
}

InvoiceInDb _invoice({
  required String id,
  required String docNumber,
  required int total,
  required int amountPaid,
}) {
  return InvoiceInDb(
    id: id,
    docNumber: docNumber,
    branchId: 'branch-1',
    clientId: 'client-1',
    clientInfo: ClientInfo(name: 'Cliente Demo', group: 'General'),
    paymentType: PaymentType.credit,
    bankReference: '',
    status: InvoiceStatus.open,
    saleItems: const [],
    totalCost: total ~/ 2,
    invoiceDiscount: 0,
    total: total,
    amountPaid: amountPaid,
    createdBy: const UserInfo(id: 'u-1', name: 'Cajero'),
    createdAt: DateTime(2026, 12, 1, 10),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  test('genera ticket minimizado de estado de cuenta en 80 mm y 58 mm', () async {
    final invoices = [
      _invoice(id: 'inv-1', docNumber: 'FAC-001', total: 100000, amountPaid: 30000),
      _invoice(id: 'inv-2', docNumber: 'FAC-002', total: 50000, amountPaid: 0),
    ];

    for (final size in const [PaperSize.mm80, PaperSize.mm58]) {
      final bytes = await generateTicketPdfFromStatement(
        client: _client(),
        branch: _branch(),
        invoices: invoices,
        devolutions: const [],
        creditNotes: const [],
        paperSize: size,
        extraRightMarginMm: 0,
      );

      expect(bytes.length, greaterThan(500));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    }
  });

  test('genera ticket minimizado sin sucursal (branch null)', () async {
    final invoices = [
      _invoice(id: 'inv-1', docNumber: 'FAC-001', total: 80000, amountPaid: 20000),
    ];

    final bytes = await generateTicketPdfFromStatement(
      client: _client(),
      branch: null,
      invoices: invoices,
      devolutions: const [],
      creditNotes: const [],
      paperSize: PaperSize.mm80,
      extraRightMarginMm: 0,
    );

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
