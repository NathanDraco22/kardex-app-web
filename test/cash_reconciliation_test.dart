import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kardex_app_front/src/modules/commercial/user_operations_results/widgets/user_cash_reconciliation_card.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/cubit/read_users_arqueo_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/user_cash_arqueo_card.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_cash_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_cash_arqueo_print_entry.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_operations_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/users_cash_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/user_cash_arqueo_printer.dart';
import 'package:kardex_app_front/src/tools/printers/user_operations_printer.dart';
import 'package:kardex_business/kardex_business.dart';

UserInDb _user() => UserInDb(
  id: 'user-1',
  username: 'Carlos Cajero',
  password: '',
  role: 'Vendedor',
  branches: const ['branch-1'],
  createdAt: DateTime(2026, 1, 1),
);

BranchInDb _branch() => BranchInDb(
  id: 'branch-1',
  name: 'Sucursal Central',
  idCard: 'J0310000000001',
  address: 'Av. Principal',
  email: 'sucursal@example.com',
  phone: '8888-8888',
  isCommerce: true,
  createdAt: DateTime(2026, 1, 1),
);

TotalsResult _totalsResultWithOpeningBalance() {
  return TotalsResult(
    branchId: 'branch-1',
    receipts: const [],
    detailReceipts: const [],
    invoices: const [],
    detailInvoices: const [],
    shiftCashMovements: [
      ShiftCashMovementInDb(
        id: 'opening-1',
        branchId: 'branch-1',
        docNumber: 'MC-OP',
        type: CashMovementType.inMovement,
        amount: 50000,
        reason: 'Saldo Inicial',
        createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
        isDeleted: false,
        createdAt: DateTime(2026, 12, 1, 7),
      ),
      ShiftCashMovementInDb(
        id: 'in-regular-1',
        branchId: 'branch-1',
        docNumber: 'MC-1',
        type: CashMovementType.inMovement,
        amount: 10000,
        reason: 'Fondo adicional',
        createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
        isDeleted: false,
        createdAt: DateTime(2026, 12, 1, 8),
      ),
    ],
  );
}

TotalsResult _totalsResult() {
  return TotalsResult(
    branchId: 'branch-1',
    receipts: const [],
    detailReceipts: const [],
    invoices: const [],
    detailInvoices: const [],
    shiftCashMovements: [
      ShiftCashMovementInDb(
        id: 'in-1',
        branchId: 'branch-1',
        docNumber: 'MC-1',
        type: CashMovementType.inMovement,
        amount: 50000,
        reason: 'Fondo',
        createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
        isDeleted: false,
        createdAt: DateTime(2026, 12, 1, 8),
      ),
      ShiftCashMovementInDb(
        id: 'out-1',
        branchId: 'branch-1',
        docNumber: 'MC-2',
        type: CashMovementType.outMovement,
        amount: 10000,
        reason: 'Compra menor',
        createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
        isDeleted: false,
        createdAt: DateTime(2026, 12, 1, 10),
      ),
      ShiftCashMovementInDb(
        id: 'del-1',
        branchId: 'branch-1',
        docNumber: 'MC-3',
        type: CashMovementType.outMovement,
        amount: 99900,
        reason: 'Eliminado',
        createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
        isDeleted: true,
        createdAt: DateTime(2026, 12, 1, 11),
      ),
    ],
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  group('UserCashArqueoPolicy reconciliation', () {
    test('calculates expectedCash ignoring deleted movements', () {
      final result = _totalsResult();
      final breakdown = UserCashArqueoPolicy.expectedCashBreakdown(result);

      expect(breakdown.cashInTotal, 50000);
      expect(breakdown.cashOutTotal, 10000);
      expect(breakdown.expectedCash, 40000);
      expect(UserCashArqueoPolicy.expectedCashFromTotals(result), 40000);
    });

    test('reconcileCash detects exact, surplus and shortage', () {
      final exact = UserCashArqueoPolicy.reconcileCash(
        expectedCash: 40000,
        countedCash: 40000,
      );
      expect(exact.status, CashReconciliationStatus.exact);
      expect(exact.difference, 0);

      final surplus = UserCashArqueoPolicy.reconcileCash(
        expectedCash: 40000,
        countedCash: 42550,
      );
      expect(surplus.status, CashReconciliationStatus.surplus);
      expect(surplus.difference, 2550);

      final shortage = UserCashArqueoPolicy.reconcileCash(
        expectedCash: 40000,
        countedCash: 35000,
      );
      expect(shortage.status, CashReconciliationStatus.shortage);
      expect(shortage.difference, -5000);
    });

    test('parseCountedAmountToCents parses valid and invalid strings', () {
      expect(UserCashArqueoPolicy.parseCountedAmountToCents(''), isNull);
      expect(UserCashArqueoPolicy.parseCountedAmountToCents('  '), isNull);
      expect(UserCashArqueoPolicy.parseCountedAmountToCents('-10'), isNull);
      expect(UserCashArqueoPolicy.parseCountedAmountToCents('abc'), isNull);
      expect(UserCashArqueoPolicy.parseCountedAmountToCents('0'), 0);
      expect(UserCashArqueoPolicy.parseCountedAmountToCents('400'), 40000);
      expect(UserCashArqueoPolicy.parseCountedAmountToCents('1,250.75'), 125075);
    });
  });

  group('Cash reconciliation UI widgets', () {
    testWidgets(
      'UserCashReconciliationCard shows expected cash and updates sobrante/faltante',
      (tester) async {
        int? counted = 40000;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return UserCashReconciliationCard(
                    result: _totalsResult(),
                    countedCash: counted,
                    onCountedCashChanged: (val) => setState(() => counted = val),
                  );
                },
              ),
            ),
          ),
        );

        expect(find.text('Total de Efectivo Esperado'), findsOneWidget);
        expect(find.text('Cuadre exacto'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '450.00');
        await tester.pump();
        expect(
          find.text('+${NumberFormatter.convertToMoneyLike(5000)}'),
          findsOneWidget,
        );
        expect(find.textContaining('Sobrante'), findsNothing);

        await tester.enterText(find.byType(TextField), '350.00');
        await tester.pump();
        expect(
          find.text('-${NumberFormatter.convertToMoneyLike(5000)}'),
          findsOneWidget,
        );
        expect(find.textContaining('Faltante'), findsNothing);
      },
    );

    testWidgets(
      'UserCashReconciliationCard no duplica el saldo inicial en Mov. netos',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: UserCashReconciliationCard(
                result: _totalsResultWithOpeningBalance(),
                countedCash: null,
                onCountedCashChanged: (_) {},
              ),
            ),
          ),
        );

        expect(find.text('Total de Efectivo Esperado'), findsOneWidget);
        expect(
          find.text(
            'Saldo inicial: ${NumberFormatter.convertToMoneyLike(50000)}',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Mov. netos: +${NumberFormatter.convertToMoneyLike(10000)}',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Mov. netos: +${NumberFormatter.convertToMoneyLike(50000)}',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'UserCashArqueoCard shows counted cash field and sobrante/faltante',
      (tester) async {
        int? counted;
        final entry = UsersArqueoEntry.success(
          user: _user(),
          summary: const UserCashArqueoSummary(
            cashInvoicesTotal: 30000,
            cashInvoicesCount: 2,
            cashReceiptsTotal: 10000,
            cashReceiptsCount: 1,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return UserCashArqueoCard(
                    entry: entry,
                    countedCash: counted,
                    onCountedCashChanged: (val) => setState(() => counted = val),
                  );
                },
              ),
            ),
          ),
        );

        expect(find.text('Efectivo contado'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '400.00');
        await tester.pump();
        expect(find.text('Cuadre exacto'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '410.00');
        await tester.pump();
        expect(find.textContaining('+'), findsOneWidget);
        expect(find.textContaining('Sobrante'), findsNothing);
      },
    );
  });

  group('Print & PDF with countedCash', () {
    test('generates tickets and PDFs with countedCash without errors', () async {
      final result = _totalsResult();
      final user = _user();
      final branch = _branch();
      final date = DateTime(2026, 12, 1);
      final summary = UserCashArqueoPolicy.summarize(result);

      final opsTicket = await generateUserOperationsTicketPdf(
        result: result,
        branch: branch,
        user: user,
        date: date,
        countedCash: 42500,
        paperSize: PaperSize.mm80,
        extraRightMarginMm: 0,
      );
      expect(opsTicket, isNotEmpty);

      final opsPdf = await UserOperationsArqueoPdfTemplate(
        result: result,
        branch: branch,
        user: user,
        date: date,
        countedCash: 42500,
      ).buildDocument();
      expect(await opsPdf.save(), isNotEmpty);

      final userTicket = await generateUserCashArqueoTicketPdf(
        result: result,
        user: user,
        branch: branch,
        date: date,
        summary: summary,
        countedCash: 38000,
        extraRightMarginMm: 0,
      );
      expect(userTicket, isNotEmpty);

      final userPdf = await UserCashArqueoPdfTemplate(
        result: result,
        user: user,
        branch: branch,
        date: date,
        summary: summary,
        countedCash: 38000,
      ).buildDocument();
      expect(await userPdf.save(), isNotEmpty);

      final consolidatedTicket = await generateUsersCashArqueoTicketPdf(
        entries: [
          UserCashArqueoPrintEntry(
            user: user,
            summary: summary,
            countedCash: 40000,
          ),
        ],
        totalSummary: summary,
        branch: branch,
        date: date,
        errorCount: 0,
        extraRightMarginMm: 0,
      );
      expect(consolidatedTicket, isNotEmpty);

      final consolidatedPdf = await UsersCashArqueoPdfTemplate(
        entries: [
          UserCashArqueoPrintEntry(
            user: user,
            summary: summary,
            countedCash: 40000,
          ),
        ],
        totalSummary: summary,
        branch: branch,
        date: date,
        errorCount: 0,
      ).buildDocument();
      expect(await consolidatedPdf.save(), isNotEmpty);
    });

    test('expectedCashBreakdown excluye anulados/eliminados y resta devoluciones', () {
      final result = TotalsResult(
        branchId: 'branch-1',
        receipts: const [],
        invoices: const [],
        detailInvoices: [
          InvoiceInDb(
            id: 'inv-1',
            docNumber: 'FAC-1',
            branchId: 'branch-1',
            clientId: 'c-1',
            clientInfo: ClientInfo(name: 'Cliente', group: 'General'),
            paymentType: PaymentType.cash,
            bankReference: '',
            status: InvoiceStatus.paid,
            saleItems: const [],
            totalCost: 5000,
            invoiceDiscount: 0,
            total: 10000,
            amountPaid: 10000,
            createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
            createdAt: DateTime(2026, 12, 1, 9),
          ),
          InvoiceInDb(
            id: 'inv-cancelled',
            docNumber: 'FAC-2',
            branchId: 'branch-1',
            clientId: 'c-1',
            clientInfo: ClientInfo(name: 'Cliente', group: 'General'),
            paymentType: PaymentType.cash,
            bankReference: '',
            status: InvoiceStatus.cancelled,
            saleItems: const [],
            totalCost: 5000,
            invoiceDiscount: 0,
            total: 99900,
            amountPaid: 0,
            createdBy: const UserInfo(id: 'user-1', name: 'Carlos Cajero'),
            createdAt: DateTime(2026, 12, 1, 10),
          ),
        ],
        detailReceipts: [
          ReceiptInDb.fromJson({
            'id': 'rec-1',
            'docNumber': 'REC-1',
            'branchId': 'branch-1',
            'clientId': 'c-1',
            'clientInfo': {'name': 'Cliente', 'group': 'General'},
            'paymentMethod': 'cash',
            'total': 5000,
            'appliedInvoices': const [],
            'appliedDevolutions': const [],
            'createdBy': {'id': 'user-1', 'name': 'Carlos Cajero'},
            'createdAt': DateTime(2026, 12, 1, 11).millisecondsSinceEpoch,
            'isDeleted': false,
          }),
          ReceiptInDb.fromJson({
            'id': 'rec-del',
            'docNumber': 'REC-2',
            'branchId': 'branch-1',
            'clientId': 'c-1',
            'clientInfo': {'name': 'Cliente', 'group': 'General'},
            'paymentMethod': 'cash',
            'total': 77700,
            'appliedInvoices': const [],
            'appliedDevolutions': const [],
            'createdBy': {'id': 'user-1', 'name': 'Carlos Cajero'},
            'createdAt': DateTime(2026, 12, 1, 12).millisecondsSinceEpoch,
            'isDeleted': true,
          }),
        ],
        shiftCashMovements: _totalsResult().shiftCashMovements,
        devolutionTotal: 2500,
        devolutionCount: 1,
      );

      final breakdown = UserCashArqueoPolicy.expectedCashBreakdown(result);
      expect(breakdown.cashInvoicesTotal, 10000);
      expect(breakdown.cashReceiptsTotal, 5000);
      expect(breakdown.cashInTotal, 50000);
      expect(breakdown.cashOutTotal, 10000);
      expect(breakdown.devolutionTotal, 2500);
      // 10000 + 5000 + 50000 - 10000 - 2500 = 52500
      expect(breakdown.expectedCash, 52500);
    });
  });
}
