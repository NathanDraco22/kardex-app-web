import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_cash_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/user_cash_arqueo_printer.dart';
import 'package:kardex_business/kardex_business.dart';

const _summary = UserCashArqueoSummary(
  cashInvoicesTotal: 10_000,
  cashInvoicesCount: 2,
  cardInvoicesTotal: 4_500,
  cardInvoicesCount: 3,
  transferInvoicesTotal: 2_500,
  transferInvoicesCount: 2,
  creditInvoicesTotal: 6_200,
  creditInvoicesCount: 1,
  cashReceiptsTotal: 3_000,
  cashReceiptsCount: 1,
  cashInMovementsTotal: 2_000,
  cashInMovementsCount: 2,
  cashOutMovementsTotal: 400,
  cashOutMovementsCount: 1,
  devolutionTotal: 800,
  devolutionCount: 1,
  creditNoteTotal: 300,
  creditNoteCount: 1,
);

UserInDb _user() {
  return UserInDb(
    id: 'user-1',
    username: 'Ana Cajera',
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
    reason: 'Prueba de arqueo',
    createdBy: const UserInfo(id: 'user-1', name: 'Ana Cajera'),
    isDeleted: isDeleted,
    createdAt: DateTime(2026, 11, 28, 10),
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
        amount: 1_500,
      ),
      _movement(
        id: 'out-1',
        type: CashMovementType.outMovement,
        amount: 400,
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

  test('genera un PDF A4 válido y no vacío', () async {
    final template = UserCashArqueoPdfTemplate(
      result: _result(),
      user: _user(),
      branch: _branch(),
      date: DateTime(2026, 11, 28),
      summary: _summary,
    );

    final doc = await template.buildDocument();
    final bytes = await doc.save();

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('genera tickets térmicos válidos en 80 mm y 58 mm', () async {
    for (final size in const [PaperSize.mm80, PaperSize.mm58]) {
      final bytes = await generateUserCashArqueoTicketPdf(
        result: _result(),
        user: _user(),
        branch: _branch(),
        date: DateTime(2026, 11, 28),
        summary: _summary,
        paperSize: size,
        extraRightMarginMm: 0,
      );

      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    }
  });

  test('el nombre del archivo usa el usuario y la fecha', () {
    expect(
      buildUserCashArqueoFileName(_user(), DateTime(2026, 11, 28)),
      'arqueo_usuario_Ana_Cajera_20261128.pdf',
    );
  });

  test('genera el PDF A4 con acentos y ñ sin errores', () async {
    final template = UserCashArqueoPdfTemplate(
      result: _result(),
      user: UserInDb(
        id: 'user-2',
        username: 'Ana Muñoz',
        password: '',
        role: 'Vendedor',
        branches: const ['branch-1'],
        createdAt: DateTime(2026, 1, 1),
      ),
      branch: BranchInDb(
        id: 'branch-1',
        name: 'Sucursal Núñez',
        idCard: 'J0310000000001',
        address: 'Av. Principal',
        email: 'sucursal@example.com',
        phone: '8888-8888',
        isCommerce: true,
        createdAt: DateTime(2026, 1, 1),
      ),
      date: DateTime(2026, 11, 28),
      summary: _summary,
    );

    final doc = await template.buildDocument();
    final bytes = await doc.save();

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
