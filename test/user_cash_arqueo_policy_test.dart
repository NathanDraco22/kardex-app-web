import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/utils/user_cash_arqueo_print_summary.dart';
import 'package:kardex_business/kardex_business.dart';

UserInfo _user() => const UserInfo(id: 'user-1', name: 'Cajero');

ShiftCashMovementInDb _movement({
  required String id,
  required CashMovementType type,
  required int amount,
  String reason = 'Prueba',
  bool isDeleted = false,
}) {
  return ShiftCashMovementInDb(
    id: id,
    branchId: 'branch-1',
    docNumber: id,
    type: type,
    amount: amount,
    reason: reason,
    createdBy: _user(),
    isDeleted: isDeleted,
    createdAt: DateTime(2026, 11, 28),
  );
}

TotalsResult _result({
  List<InvoiceTotals> invoices = const [],
  List<ReceiptTotal> receipts = const [],
  List<ShiftCashMovementInDb> movements = const [],
  int devolutionTotal = 0,
  int devolutionCount = 0,
  int creditNoteTotal = 0,
  int creditNoteCount = 0,
}) {
  return TotalsResult(
    branchId: 'branch-1',
    receipts: receipts,
    detailReceipts: const [],
    invoices: invoices,
    detailInvoices: const [],
    shiftCashMovements: movements,
    devolutionTotal: devolutionTotal,
    devolutionCount: devolutionCount,
    creditNoteTotal: creditNoteTotal,
    creditNoteCount: creditNoteCount,
  );
}

void main() {
  group('UserCashArqueoPolicy', () {
    test('calcula la fórmula neta con facturas, abonos y movimientos', () {
      final result = _result(
        invoices: [
          InvoiceTotals(
            paymentType: 'cash',
            total: 10_000,
            totalCost: 0,
            count: 2,
          ),
          InvoiceTotals(
            paymentType: 'transfer',
            total: 5_000,
            totalCost: 0,
            count: 1,
          ),
        ],
        receipts: [
          ReceiptTotal(paymentMethod: PaymentMethod.cash, total: 3_000, count: 1),
          ReceiptTotal(
            paymentMethod: PaymentMethod.card,
            total: 2_000,
            count: 1,
          ),
        ],
        movements: [
          _movement(
            id: 'in-1',
            type: CashMovementType.inMovement,
            amount: 1_500,
          ),
          _movement(
            id: 'in-2',
            type: CashMovementType.inMovement,
            amount: 500,
          ),
          _movement(
            id: 'out-1',
            type: CashMovementType.outMovement,
            amount: 400,
          ),
        ],
        devolutionTotal: 800,
        devolutionCount: 1,
        creditNoteTotal: 300,
        creditNoteCount: 1,
      );

      final summary = UserCashArqueoPolicy.summarize(result);

      expect(summary.cashInvoicesTotal, 10_000);
      expect(summary.cashInvoicesCount, 2);
      expect(summary.cashReceiptsTotal, 3_000);
      expect(summary.cashReceiptsCount, 1);
      expect(summary.cashInMovementsTotal, 2_000);
      expect(summary.cashInMovementsCount, 2);
      expect(summary.cashOutMovementsTotal, 400);
      expect(summary.cashOutMovementsCount, 1);
      expect(summary.creditNoteTotal, 300);
      expect(summary.creditNoteCount, 1);
      expect(summary.netCash, 13_800);
    });

    test('las notas de crédito son informativas y no restan del neto', () {
      final withoutNotes = UserCashArqueoPolicy.summarize(
        _result(
          invoices: [
            InvoiceTotals(
              paymentType: 'cash',
              total: 10_000,
              totalCost: 0,
              count: 1,
            ),
          ],
        ),
      );
      final withNotes = UserCashArqueoPolicy.summarize(
        _result(
          invoices: [
            InvoiceTotals(
              paymentType: 'cash',
              total: 10_000,
              totalCost: 0,
              count: 1,
            ),
          ],
          creditNoteTotal: 5_000,
          creditNoteCount: 2,
        ),
      );

      expect(withNotes.netCash, withoutNotes.netCash);
      expect(withNotes.netCash, 10_000);
      expect(withNotes.creditNoteTotal, 5_000);
      expect(withNotes.creditNoteCount, 2);
    });

    test('devuelve ceros con un resultado vacío', () {
      final summary = UserCashArqueoPolicy.summarize(_result());

      expect(summary.netCash, 0);
      expect(summary.cashInvoicesCount, 0);
      expect(summary.cashReceiptsCount, 0);
      expect(summary.cashInMovementsCount, 0);
      expect(summary.cashOutMovementsCount, 0);
    });

    test('ignora movimientos eliminados, ventas a crédito y otros métodos', () {
      final result = _result(
        invoices: [
          InvoiceTotals(
            paymentType: 'credit',
            total: 50_000,
            totalCost: 0,
            count: 1,
          ),
        ],
        receipts: [
          ReceiptTotal(
            paymentMethod: PaymentMethod.transfer,
            total: 20_000,
            count: 1,
          ),
        ],
        movements: [
          _movement(
            id: 'deleted-in',
            type: CashMovementType.inMovement,
            amount: 9_999,
            isDeleted: true,
          ),
          _movement(
            id: 'deleted-out',
            type: CashMovementType.outMovement,
            amount: 8_888,
            isDeleted: true,
          ),
        ],
      );

      final summary = UserCashArqueoPolicy.summarize(result);

      expect(summary.netCash, 0);
      expect(summary.cashInvoicesCount, 0);
      expect(summary.cashReceiptsCount, 0);
      expect(summary.cashInMovementsTotal, 0);
      expect(summary.cashOutMovementsTotal, 0);
    });

    test('agrega dos resúmenes sumando montos, conteos y notas', () {
      const first = UserCashArqueoSummary(
        cashInvoicesTotal: 10_000,
        cashInvoicesCount: 2,
        cashReceiptsTotal: 3_000,
        cashReceiptsCount: 1,
        cashInMovementsTotal: 2_000,
        cashInMovementsCount: 3,
        cashOutMovementsTotal: 400,
        cashOutMovementsCount: 1,
        devolutionTotal: 800,
        devolutionCount: 1,
        creditNoteTotal: 300,
        creditNoteCount: 1,
      );
      const second = UserCashArqueoSummary(
        cashInvoicesTotal: 5_000,
        cashInvoicesCount: 1,
        cashReceiptsTotal: 1_000,
        cashReceiptsCount: 2,
        cashInMovementsTotal: 500,
        cashInMovementsCount: 1,
        cashOutMovementsTotal: 200,
        cashOutMovementsCount: 1,
        devolutionTotal: 100,
        devolutionCount: 1,
        creditNoteTotal: 50,
        creditNoteCount: 2,
      );

      final total = UserCashArqueoPolicy.aggregate([first, second]);

      expect(total.cashInvoicesTotal, 15_000);
      expect(total.cashInvoicesCount, 3);
      expect(total.cashReceiptsTotal, 4_000);
      expect(total.cashReceiptsCount, 3);
      expect(total.cashInMovementsTotal, 2_500);
      expect(total.cashInMovementsCount, 4);
      expect(total.cashOutMovementsTotal, 600);
      expect(total.cashOutMovementsCount, 2);
      expect(total.devolutionTotal, 900);
      expect(total.devolutionCount, 2);
      expect(total.creditNoteTotal, 350);
      expect(total.creditNoteCount, 3);
      expect(total.netCash, 20_000);
    });

    test('agrega una lista vacía en ceros', () {
      final total = UserCashArqueoPolicy.aggregate(const []);

      expect(total.netCash, 0);
      expect(total.cashInvoicesCount, 0);
      expect(total.cashReceiptsCount, 0);
      expect(total.cashInMovementsCount, 0);
      expect(total.cashOutMovementsCount, 0);
      expect(total.devolutionCount, 0);
      expect(total.creditNoteCount, 0);
    });

    test('summarize separa el saldo inicial de las entradas regulares', () {
      final result = _result(
        invoices: [
          InvoiceTotals(
            paymentType: 'cash',
            total: 10_000,
            totalCost: 0,
            count: 2,
          ),
        ],
        movements: [
          _movement(
            id: 'open-1',
            type: CashMovementType.inMovement,
            amount: 5_000,
            reason: 'Saldo Inicial',
          ),
          _movement(
            id: 'in-1',
            type: CashMovementType.inMovement,
            amount: 1_000,
            reason: 'Fondo adicional',
          ),
          _movement(
            id: 'out-1',
            type: CashMovementType.outMovement,
            amount: 400,
          ),
        ],
        devolutionTotal: 800,
        devolutionCount: 1,
      );

      final summary = UserCashArqueoPolicy.summarize(result);

      // cashInMovementsTotal es inclusivo (compatibilidad con backend).
      expect(summary.cashInMovementsTotal, 6_000);
      expect(summary.cashInMovementsCount, 2);
      expect(summary.initialBalanceTotal, 5_000);
      expect(summary.initialBalanceCount, 1);
      expect(summary.regularCashInMovementsTotal, 1_000);
      // netCash incluye el saldo inicial.
      expect(summary.netCash, 10_000 + 5_000 + 1_000 - 400 - 800);
    });

    test('regularCashInMovementsTotal excluye solo el saldo inicial', () {
      const summary = UserCashArqueoSummary(
        cashInMovementsTotal: 8_000,
        cashInMovementsCount: 3,
        initialBalanceTotal: 5_000,
        initialBalanceCount: 1,
      );

      expect(summary.regularCashInMovementsTotal, 3_000);
      expect(summary.netCash, 8_000);
    });

    test('agrega saldo inicial y entradas regulares de varios usuarios', () {
      const first = UserCashArqueoSummary(
        cashInMovementsTotal: 6_000,
        cashInMovementsCount: 2,
        initialBalanceTotal: 5_000,
        initialBalanceCount: 1,
      );
      const second = UserCashArqueoSummary(
        cashInMovementsTotal: 3_000,
        cashInMovementsCount: 1,
        initialBalanceTotal: 0,
        initialBalanceCount: 0,
      );

      final total = UserCashArqueoPolicy.aggregate([first, second]);

      expect(total.cashInMovementsTotal, 9_000);
      expect(total.cashInMovementsCount, 3);
      expect(total.initialBalanceTotal, 5_000);
      expect(total.initialBalanceCount, 1);
      expect(total.regularCashInMovementsTotal, 4_000);
      expect(total.netCash, 9_000);
    });

    test('expectedCashBreakdown separa saldo inicial sin alterar totales', () {
      final result = _result(
        movements: [
          _movement(
            id: 'open-1',
            type: CashMovementType.inMovement,
            amount: 5_000,
            reason: 'Saldo Inicial',
          ),
          _movement(
            id: 'in-1',
            type: CashMovementType.inMovement,
            amount: 1_000,
            reason: 'Fondo adicional',
          ),
          _movement(
            id: 'out-1',
            type: CashMovementType.outMovement,
            amount: 400,
          ),
        ],
      );

      final breakdown = UserCashArqueoPolicy.expectedCashBreakdown(result);

      expect(breakdown.cashInTotal, 6_000);
      expect(breakdown.regularCashInTotal, 1_000);
      expect(breakdown.initialBalanceTotal, 5_000);
      expect(breakdown.cashOutTotal, 400);
      expect(breakdown.expectedCash, 6_000 - 400);
    });

    test('el resumen de impresión se recalcula desde el TotalsResult', () {
      const compositeSummary = UserCashArqueoSummary(
        cashInvoicesTotal: 99_000,
        cashInvoicesCount: 9,
      );
      final result = _result(
        invoices: [
          InvoiceTotals(
            paymentType: 'cash',
            total: 7_000,
            totalCost: 0,
            count: 1,
          ),
        ],
      );

      final printSummary = buildUserCashArqueoPrintSummary(result);

      expect(compositeSummary.netCash, 99_000);
      expect(printSummary.cashInvoicesTotal, 7_000);
      expect(printSummary.cashInvoicesCount, 1);
      expect(printSummary.netCash, 7_000);
    });

    test('incluye ventas con tarjeta y a crédito como informativas sin sumar al neto', () {
      final result = _result(
        invoices: [
          InvoiceTotals(
            paymentType: 'cash',
            total: 10_000,
            totalCost: 0,
            count: 2,
          ),
          InvoiceTotals(
            paymentType: 'card',
            total: 4_500,
            totalCost: 0,
            count: 3,
          ),
          InvoiceTotals(
            paymentType: 'transfer',
            total: 2_500,
            totalCost: 0,
            count: 2,
          ),
          InvoiceTotals(
            paymentType: 'credit',
            total: 8_000,
            totalCost: 0,
            count: 1,
          ),
        ],
      );

      final summary = UserCashArqueoPolicy.summarize(result);

      expect(summary.cashInvoicesTotal, 10_000);
      expect(summary.cashInvoicesCount, 2);
      expect(summary.cardInvoicesTotal, 4_500);
      expect(summary.cardInvoicesCount, 3);
      expect(summary.transferInvoicesTotal, 2_500);
      expect(summary.transferInvoicesCount, 2);
      expect(summary.creditInvoicesTotal, 8_000);
      expect(summary.creditInvoicesCount, 1);
      expect(summary.netCash, 10_000);
      expect(summary.totalGeneral, 17_000);

      final aggregated = UserCashArqueoPolicy.aggregate([summary, summary]);
      expect(aggregated.cardInvoicesTotal, 9_000);
      expect(aggregated.cardInvoicesCount, 6);
      expect(aggregated.transferInvoicesTotal, 5_000);
      expect(aggregated.transferInvoicesCount, 4);
      expect(aggregated.creditInvoicesTotal, 16_000);
      expect(aggregated.creditInvoicesCount, 2);
      expect(aggregated.netCash, 20_000);
      expect(aggregated.totalGeneral, 34_000);
    });
  });
}
