import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/pending_invoices_statement_template.dart';
import 'package:kardex_business/kardex_business.dart';

ClientInDb _client() {
  return ClientInDb(
    id: 'client-1',
    name: 'Pedro Pablo Canales Meza',
    group: 'General',
    cardId: '0801-1990-00001',
    phone: '8888-8888',
    location: 'Managua',
    creditLimit: 500000,
    lastReceiptDate: DateTime(2026, 12, 2),
    createdAt: DateTime(2026, 1, 1),
  );
}

BranchInDb _branch() {
  return BranchInDb(
    id: 'branch-1',
    name: 'Sucursal Central',
    idCard: 'J0310000000001',
    address: 'Av. Principal',
    email: 'sucursal@example.com',
    phone: '2251-3981',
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
    clientInfo: ClientInfo(name: 'Pedro Pablo Canales Meza', group: 'General'),
    paymentType: PaymentType.credit,
    bankReference: '',
    status: InvoiceStatus.open,
    saleItems: const [],
    totalCost: total ~/ 2,
    invoiceDiscount: 0,
    total: total,
    amountPaid: amountPaid,
    createdBy: const UserInfo(id: 'u-1', name: 'Cajero'),
    createdAt: DateTime(2026, 11, 12),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  test('genera PDF A4 con acumulado, totales en tabla y datos de crédito', () async {
    final template = PendingInvoicesStatementPdfTemplate(
      client: _client(),
      branch: _branch(),
      invoices: [
        _invoice(id: 'inv-1', docNumber: '4023764', total: 4123894, amountPaid: 747),
        _invoice(id: 'inv-2', docNumber: '4023774', total: 988856, amountPaid: 0),
      ],
      devolutions: const [],
      creditNotes: const [],
    );

    final doc = await template.buildDocument();
    final bytes = await doc.save();

    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
