import 'package:kardex_business/src/domain/models/receipt/receipt_model.dart';
import 'package:kardex_business/src/domain/models/reports/totals_result.dart';
import 'package:kardex_business/src/domain/models/shift_cash_movement_model/shift_cash_movement_model.dart';

/// Resumen neto de efectivo de un usuario para un solo día.
///
/// Todos los montos están en centavos y las cantidades representan documentos
/// o movimientos contabilizados.
class UserCashArqueoSummary {
  const UserCashArqueoSummary({
    this.cashInvoicesTotal = 0,
    this.cashInvoicesCount = 0,
    this.cardInvoicesTotal = 0,
    this.cardInvoicesCount = 0,
    this.transferInvoicesTotal = 0,
    this.transferInvoicesCount = 0,
    this.creditInvoicesTotal = 0,
    this.creditInvoicesCount = 0,
    this.cashReceiptsTotal = 0,
    this.cashReceiptsCount = 0,
    this.cashInMovementsTotal = 0,
    this.cashInMovementsCount = 0,
    this.cashOutMovementsTotal = 0,
    this.cashOutMovementsCount = 0,
    this.devolutionTotal = 0,
    this.devolutionCount = 0,
    this.creditNoteTotal = 0,
    this.creditNoteCount = 0,
  });

  final int cashInvoicesTotal;
  final int cashInvoicesCount;
  final int cardInvoicesTotal;
  final int cardInvoicesCount;
  final int transferInvoicesTotal;
  final int transferInvoicesCount;
  final int creditInvoicesTotal;
  final int creditInvoicesCount;
  final int cashReceiptsTotal;
  final int cashReceiptsCount;
  final int cashInMovementsTotal;
  final int cashInMovementsCount;
  final int cashOutMovementsTotal;
  final int cashOutMovementsCount;
  final int devolutionTotal;
  final int devolutionCount;
  final int creditNoteTotal;
  final int creditNoteCount;

  /// Efectivo neto del usuario:
  /// facturas contado + abonos contado + entradas - salidas
  /// - devoluciones confirmadas.
  ///
  /// Las notas de crédito de monto son informativas y no afectan el efectivo.
  int get netCash =>
      cashInvoicesTotal +
      cashReceiptsTotal +
      cashInMovementsTotal -
      cashOutMovementsTotal -
      devolutionTotal;

  /// Total cobrado (efectivo neto + facturas con tarjeta + transferencias), sin incluir créditos.
  int get totalGeneral => netCash + cardInvoicesTotal + transferInvoicesTotal;
}

/// Reglas puras del arqueo de efectivo por usuario.
class UserCashArqueoPolicy {
  const UserCashArqueoPolicy();

  /// Nota informativa para los comprobantes impresos del arqueo.
  static const String informativePaymentsNote =
      'Nota: Las ventas a crédito, con tarjeta o transferencia son informativas y no se suman al dinero en efectivo.';

  static UserCashArqueoSummary summarize(TotalsResult result) {
    var cashInvoicesTotal = 0;
    var cashInvoicesCount = 0;
    var cardInvoicesTotal = 0;
    var cardInvoicesCount = 0;
    var transferInvoicesTotal = 0;
    var transferInvoicesCount = 0;
    var creditInvoicesTotal = 0;
    var creditInvoicesCount = 0;
    for (final invoice in result.invoices) {
      if (invoice.paymentType == 'cash') {
        cashInvoicesTotal += invoice.total;
        cashInvoicesCount += invoice.count;
      } else if (invoice.paymentType == 'card') {
        cardInvoicesTotal += invoice.total;
        cardInvoicesCount += invoice.count;
      } else if (invoice.paymentType == 'transfer') {
        transferInvoicesTotal += invoice.total;
        transferInvoicesCount += invoice.count;
      } else if (invoice.paymentType == 'credit') {
        creditInvoicesTotal += invoice.total;
        creditInvoicesCount += invoice.count;
      }
    }

    var cashReceiptsTotal = 0;
    var cashReceiptsCount = 0;
    for (final receipt in result.receipts) {
      if (receipt.paymentMethod == PaymentMethod.cash) {
        cashReceiptsTotal += receipt.total;
        cashReceiptsCount += receipt.count;
      }
    }

    var cashInMovementsTotal = 0;
    var cashInMovementsCount = 0;
    var cashOutMovementsTotal = 0;
    var cashOutMovementsCount = 0;
    for (final movement in result.shiftCashMovements) {
      if (movement.isDeleted) continue;

      switch (movement.type) {
        case CashMovementType.inMovement:
          cashInMovementsTotal += movement.amount;
          cashInMovementsCount += 1;
        case CashMovementType.outMovement:
          cashOutMovementsTotal += movement.amount;
          cashOutMovementsCount += 1;
      }
    }

    return UserCashArqueoSummary(
      cashInvoicesTotal: cashInvoicesTotal,
      cashInvoicesCount: cashInvoicesCount,
      cardInvoicesTotal: cardInvoicesTotal,
      cardInvoicesCount: cardInvoicesCount,
      transferInvoicesTotal: transferInvoicesTotal,
      transferInvoicesCount: transferInvoicesCount,
      creditInvoicesTotal: creditInvoicesTotal,
      creditInvoicesCount: creditInvoicesCount,
      cashReceiptsTotal: cashReceiptsTotal,
      cashReceiptsCount: cashReceiptsCount,
      cashInMovementsTotal: cashInMovementsTotal,
      cashInMovementsCount: cashInMovementsCount,
      cashOutMovementsTotal: cashOutMovementsTotal,
      cashOutMovementsCount: cashOutMovementsCount,
      devolutionTotal: result.devolutionTotal,
      devolutionCount: result.devolutionCount,
      creditNoteTotal: result.creditNoteTotal,
      creditNoteCount: result.creditNoteCount,
    );
  }

  /// Suma todos los campos de los resúmenes individuales.
  ///
  /// Con una colección vacía devuelve un resumen en ceros.
  static UserCashArqueoSummary aggregate(
    Iterable<UserCashArqueoSummary> summaries,
  ) {
    var cashInvoicesTotal = 0;
    var cashInvoicesCount = 0;
    var cardInvoicesTotal = 0;
    var cardInvoicesCount = 0;
    var transferInvoicesTotal = 0;
    var transferInvoicesCount = 0;
    var creditInvoicesTotal = 0;
    var creditInvoicesCount = 0;
    var cashReceiptsTotal = 0;
    var cashReceiptsCount = 0;
    var cashInMovementsTotal = 0;
    var cashInMovementsCount = 0;
    var cashOutMovementsTotal = 0;
    var cashOutMovementsCount = 0;
    var devolutionTotal = 0;
    var devolutionCount = 0;
    var creditNoteTotal = 0;
    var creditNoteCount = 0;

    for (final summary in summaries) {
      cashInvoicesTotal += summary.cashInvoicesTotal;
      cashInvoicesCount += summary.cashInvoicesCount;
      cardInvoicesTotal += summary.cardInvoicesTotal;
      cardInvoicesCount += summary.cardInvoicesCount;
      transferInvoicesTotal += summary.transferInvoicesTotal;
      transferInvoicesCount += summary.transferInvoicesCount;
      creditInvoicesTotal += summary.creditInvoicesTotal;
      creditInvoicesCount += summary.creditInvoicesCount;
      cashReceiptsTotal += summary.cashReceiptsTotal;
      cashReceiptsCount += summary.cashReceiptsCount;
      cashInMovementsTotal += summary.cashInMovementsTotal;
      cashInMovementsCount += summary.cashInMovementsCount;
      cashOutMovementsTotal += summary.cashOutMovementsTotal;
      cashOutMovementsCount += summary.cashOutMovementsCount;
      devolutionTotal += summary.devolutionTotal;
      devolutionCount += summary.devolutionCount;
      creditNoteTotal += summary.creditNoteTotal;
      creditNoteCount += summary.creditNoteCount;
    }

    return UserCashArqueoSummary(
      cashInvoicesTotal: cashInvoicesTotal,
      cashInvoicesCount: cashInvoicesCount,
      cardInvoicesTotal: cardInvoicesTotal,
      cardInvoicesCount: cardInvoicesCount,
      transferInvoicesTotal: transferInvoicesTotal,
      transferInvoicesCount: transferInvoicesCount,
      creditInvoicesTotal: creditInvoicesTotal,
      creditInvoicesCount: creditInvoicesCount,
      cashReceiptsTotal: cashReceiptsTotal,
      cashReceiptsCount: cashReceiptsCount,
      cashInMovementsTotal: cashInMovementsTotal,
      cashInMovementsCount: cashInMovementsCount,
      cashOutMovementsTotal: cashOutMovementsTotal,
      cashOutMovementsCount: cashOutMovementsCount,
      devolutionTotal: devolutionTotal,
      devolutionCount: devolutionCount,
      creditNoteTotal: creditNoteTotal,
      creditNoteCount: creditNoteCount,
    );
  }
}
