import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_operations_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/user_operations_printer.dart';
import 'package:kardex_business/kardex_business.dart';

UserInDb _user() {
  return UserInDb(
    id: 'user-1',
    username: 'Carlos Cajero',
    password: '',
    role: 'Vendedor',
    branches: const ['branch-1'],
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
    phone: '8888-8888',
    isCommerce: true,
    createdAt: DateTime(2026, 1, 1),
  );
}

ShiftCashMovementInDb _movement({
  required String id,
  required CashMovementType type,
  required int amount,
  bool isDeleted = false,
}) {
  return ShiftCashMovementInDb(
    id: id,
    branchId: 'branch-1',
    docNumber: id,
    type: type,
    amount: amount,
    reason: 'Movimiento de prueba',
    createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
    isDeleted: isDeleted,
    createdAt: DateTime(2026, 12, 1, 10),
  );
}

TotalsResult _result() {
  return TotalsResult(
    branchId: 'branch-1',
    receipts: const [],
    detailReceipts: const [],
    invoices: const [],
    detailInvoices: const [],
    shiftCashMovements: [
      _movement(
        id: 'in-1',
        type: CashMovementType.inMovement,
        amount: 2_500,
      ),
      _movement(
        id: 'out-1',
        type: CashMovementType.outMovement,
        amount: 600,
      ),
      _movement(
        id: 'deleted-1',
        type: CashMovementType.inMovement,
        amount: 9_999,
        isDeleted: true,
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  test('genera tickets térmicos válidos en 80 mm y 58 mm', () async {
    for (final size in const [PaperSize.mm80, PaperSize.mm58]) {
      final bytes = await generateUserOperationsTicketPdf(
        result: _result(),
        branch: _branch(),
        user: _user(),
        date: DateTime(2026, 12, 1),
        paperSize: size,
        extraRightMarginMm: 0,
      );

      expect(bytes.length, greaterThan(500));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    }
  });

  test('genera ticket válido cuando user es null (Todos los Usuarios)', () async {
    final bytes = await generateUserOperationsTicketPdf(
      result: _result(),
      branch: _branch(),
      date: DateTime(2026, 12, 1),
      paperSize: PaperSize.mm80,
      extraRightMarginMm: 0,
    );

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('genera PDF A4 de UserOperationsArqueoPdfTemplate con nota informativa', () async {
    final template = UserOperationsArqueoPdfTemplate(
      result: _result(),
      branch: _branch(),
      user: _user(),
      date: DateTime(2026, 12, 1),
    );

    final doc = await template.buildDocument();
    final bytes = await doc.save();

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('buildUserOperationsFileName formatea usuario y todos', () {
    final date = DateTime(2026, 12, 1);

    expect(
      buildUserOperationsFileName(_user(), date),
      'arqueo_operaciones_Carlos_Cajero_20261201.pdf',
    );
    expect(
      buildUserOperationsFileName(null, date),
      'arqueo_operaciones_todos_20261201.pdf',
    );
  });
}
