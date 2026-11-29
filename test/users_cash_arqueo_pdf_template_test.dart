import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_cash_arqueo_print_entry.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/users_cash_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/user_cash_arqueo_printer.dart';
import 'package:kardex_business/kardex_business.dart';

const _anaSummary = UserCashArqueoSummary(
  cashInvoicesTotal: 10_000,
  cashInvoicesCount: 2,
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

const _luisSummary = UserCashArqueoSummary(
  cashInvoicesTotal: 5_000,
  cashInvoicesCount: 1,
  cashReceiptsTotal: 1_000,
  cashReceiptsCount: 1,
  cashInMovementsTotal: 500,
  cashInMovementsCount: 1,
  cashOutMovementsTotal: 200,
  cashOutMovementsCount: 1,
  devolutionTotal: 100,
  devolutionCount: 1,
  creditNoteTotal: 50,
  creditNoteCount: 1,
);

const _totalSummary = UserCashArqueoSummary(
  cashInvoicesTotal: 15_000,
  cashInvoicesCount: 3,
  cashReceiptsTotal: 4_000,
  cashReceiptsCount: 2,
  cashInMovementsTotal: 2_500,
  cashInMovementsCount: 3,
  cashOutMovementsTotal: 600,
  cashOutMovementsCount: 2,
  devolutionTotal: 900,
  devolutionCount: 2,
  creditNoteTotal: 350,
  creditNoteCount: 2,
);

UserInDb _user(String id, String username) {
  return UserInDb(
    id: id,
    username: username,
    password: '',
    role: 'Vendedor',
    branches: const ['branch-1'],
    createdAt: DateTime(2026, 1, 1),
  );
}

BranchInDb _branch() {
  return BranchInDb(
    id: 'branch-1',
    name: 'Sucursal Núñez',
    idCard: 'J0310000000001',
    address: 'Av. Principal',
    email: 'sucursal@example.com',
    phone: '8888-8888',
    isCommerce: true,
    createdAt: DateTime(2026, 1, 1),
  );
}

List<UserCashArqueoPrintEntry> _entries() {
  return [
    UserCashArqueoPrintEntry(
      user: _user('user-1', 'Ana Muñoz'),
      summary: _anaSummary,
    ),
    UserCashArqueoPrintEntry(
      user: _user('user-2', 'Luis Peña'),
      summary: _luisSummary,
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('genera el PDF A4 consolidado con dos usuarios', () async {
    final template = UsersCashArqueoPdfTemplate(
      entries: _entries(),
      totalSummary: _totalSummary,
      branch: _branch(),
      date: DateTime(2026, 11, 28),
      errorCount: 1,
    );

    final doc = await template.buildDocument();
    final bytes = await doc.save();

    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('genera el ticket consolidado con nombres acentuados', () async {
    for (final size in const [PaperSize.mm80, PaperSize.mm58]) {
      final bytes = await generateUsersCashArqueoTicketPdf(
        entries: _entries(),
        totalSummary: _totalSummary,
        branch: _branch(),
        date: DateTime(2026, 11, 28),
        errorCount: 1,
        paperSize: size,
        extraRightMarginMm: 0,
      );

      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    }
  });

  test('el nombre del consolidado usa la fecha', () {
    expect(
      buildUsersCashArqueoFileName(DateTime(2026, 11, 28)),
      'arqueo_usuarios_20261128.pdf',
    );
  });
}
