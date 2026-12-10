import 'package:kardex_business/src/core/policies/cash_movements/cash_movement_policy.dart';
import 'package:kardex_business/src/domain/models/common/sale_item_model.dart';
import 'package:kardex_business/src/domain/models/composite/users_cash_arqueo_composite.dart';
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
    this.initialBalanceTotal = 0,
    this.initialBalanceCount = 0,
    this.cashOutMovementsTotal = 0,
    this.cashOutMovementsCount = 0,
    this.devolutionTotal = 0,
    this.devolutionCount = 0,
    this.creditNoteTotal = 0,
    this.creditNoteCount = 0,
    this.cardByBank = const [],
    this.transferByBank = const [],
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
  final int initialBalanceTotal;
  final int initialBalanceCount;
  final int cashOutMovementsTotal;
  final int cashOutMovementsCount;
  final int devolutionTotal;
  final int devolutionCount;
  final int creditNoteTotal;
  final int creditNoteCount;
  final List<BankBreakdownItemModel> cardByBank;
  final List<BankBreakdownItemModel> transferByBank;

  /// Entradas de caja regulares: excluye el saldo inicial, que sí forma
  /// parte de [cashInMovementsTotal] por compatibilidad con el backend.
  int get regularCashInMovementsTotal =>
      cashInMovementsTotal - initialBalanceTotal;

  /// Efectivo neto del usuario:
  /// facturas contado + abonos contado + entradas (incluye saldo inicial)
  /// - salidas - devoluciones confirmadas.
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

/// Estado del cuadre entre el efectivo contado y el efectivo esperado.
enum CashReconciliationStatus {
  /// Cuadre exacto (`difference == 0`).
  exact,

  /// Sobrante (`difference > 0`).
  surplus,

  /// Faltante (`difference < 0`).
  shortage,
}

/// Resultado del cuadre de efectivo (todos los montos en centavos).
class CashReconciliationResult {
  const CashReconciliationResult({
    required this.expectedCash,
    required this.countedCash,
    required this.difference,
    required this.status,
  });

  final int expectedCash;
  final int countedCash;

  /// Diferencia `countedCash - expectedCash` en centavos.
  final int difference;
  final CashReconciliationStatus status;
}

/// Reglas puras del arqueo de efectivo por usuario.
class UserCashArqueoPolicy {
  const UserCashArqueoPolicy();

  /// Nota informativa para los comprobantes impresos del arqueo.
  static const String informativePaymentsNote =
      'Nota: Las ventas a crédito, con tarjeta o transferencia son informativas y no se suman al dinero en efectivo.';

  /// Desglosa el efectivo esperado de un [TotalsResult] en centavos:
  /// facturas en efectivo + abonos en efectivo + entradas activas - salidas activas
  /// - devoluciones confirmadas.
  static ({
    int cashInvoicesTotal,
    int cashReceiptsTotal,
    int cashInTotal,
    int regularCashInTotal,
    int initialBalanceTotal,
    int cashOutTotal,
    int devolutionTotal,
    int expectedCash,
  })
  expectedCashBreakdown(TotalsResult result) {
    final cashInvoicesTotal = result.detailInvoices
        .where((inv) => !inv.isCancelled && inv.paymentType == PaymentType.cash)
        .fold<int>(0, (prev, inv) => prev + inv.total);
    final cashReceiptsTotal = result.detailReceipts
        .where((rec) => !rec.isCancelled && rec.paymentMethod == PaymentMethod.cash)
        .fold<int>(0, (prev, rec) => prev + rec.total);

    var cashInTotal = 0;
    var initialBalanceTotal = 0;
    var cashOutTotal = 0;
    for (final movement in result.shiftCashMovements) {
      if (movement.isDeleted) continue;
      switch (movement.type) {
        case CashMovementType.inMovement:
          cashInTotal += movement.amount;
          if (CashMovementPolicy.isOpeningBalance(movement)) {
            initialBalanceTotal += movement.amount;
          }
        case CashMovementType.outMovement:
          cashOutTotal += movement.amount;
      }
    }

    final regularCashInTotal = cashInTotal - initialBalanceTotal;
    final devolutionTotal = result.devolutionTotal;
    final expectedCash =
        cashInvoicesTotal + cashReceiptsTotal + cashInTotal - cashOutTotal - devolutionTotal;
    return (
      cashInvoicesTotal: cashInvoicesTotal,
      cashReceiptsTotal: cashReceiptsTotal,
      cashInTotal: cashInTotal,
      regularCashInTotal: regularCashInTotal,
      initialBalanceTotal: initialBalanceTotal,
      cashOutTotal: cashOutTotal,
      devolutionTotal: devolutionTotal,
      expectedCash: expectedCash,
    );
  }

  /// Efectivo esperado en centavos a partir de [TotalsResult].
  static int expectedCashFromTotals(TotalsResult result) {
    return expectedCashBreakdown(result).expectedCash;
  }

  /// Compara [countedCash] contra [expectedCash] (ambos en centavos).
  static CashReconciliationResult reconcileCash({
    required int expectedCash,
    required int countedCash,
  }) {
    final difference = countedCash - expectedCash;
    final status = switch (difference) {
      0 => CashReconciliationStatus.exact,
      > 0 => CashReconciliationStatus.surplus,
      _ => CashReconciliationStatus.shortage,
    };

    return CashReconciliationResult(
      expectedCash: expectedCash,
      countedCash: countedCash,
      difference: difference,
      status: status,
    );
  }

  /// Convierte un texto decimal (ej. `"1,250.50"`) a centavos; retorna `null`
  /// si está vacío o no es un monto numérico no negativo válido.
  static int? parseCountedAmountToCents(String rawText) {
    final normalized = rawText.trim().replaceAll(',', '');
    if (normalized.isEmpty) return null;

    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed < 0) {
      return null;
    }

    return (parsed * 100).round();
  }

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
    var hasMixedSummaryFromReceipts = false;
    for (final receipt in result.receipts) {
      if (receipt.paymentMethod == PaymentMethod.cash) {
        cashReceiptsTotal += receipt.total;
        cashReceiptsCount += receipt.count;
      } else if (receipt.paymentMethod == PaymentMethod.card &&
          receipt.mixedTotal > 0) {
        cardInvoicesTotal += receipt.mixedTotal;
        cardInvoicesCount += receipt.mixedCount;
        hasMixedSummaryFromReceipts = true;
      } else if (receipt.paymentMethod == PaymentMethod.transfer &&
          receipt.mixedTotal > 0) {
        transferInvoicesTotal += receipt.mixedTotal;
        transferInvoicesCount += receipt.mixedCount;
        hasMixedSummaryFromReceipts = true;
      }
    }

    if (!hasMixedSummaryFromReceipts) {
      for (final receipt in result.detailReceipts) {
        if (!receipt.isMixedPayment || receipt.isCancelled) continue;
        if (receipt.paymentMethod == PaymentMethod.card) {
          cardInvoicesTotal += receipt.total;
          cardInvoicesCount += 1;
        } else if (receipt.paymentMethod == PaymentMethod.transfer) {
          transferInvoicesTotal += receipt.total;
          transferInvoicesCount += 1;
        }
      }
    }

    var cashInMovementsTotal = 0;
    var cashInMovementsCount = 0;
    var initialBalanceTotal = 0;
    var initialBalanceCount = 0;
    var cashOutMovementsTotal = 0;
    var cashOutMovementsCount = 0;
    for (final movement in result.shiftCashMovements) {
      if (movement.isDeleted) continue;

      switch (movement.type) {
        case CashMovementType.inMovement:
          cashInMovementsTotal += movement.amount;
          cashInMovementsCount += 1;
          if (CashMovementPolicy.isOpeningBalance(movement)) {
            initialBalanceTotal += movement.amount;
            initialBalanceCount += 1;
          }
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
      initialBalanceTotal: initialBalanceTotal,
      initialBalanceCount: initialBalanceCount,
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
    var initialBalanceTotal = 0;
    var initialBalanceCount = 0;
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
      initialBalanceTotal += summary.initialBalanceTotal;
      initialBalanceCount += summary.initialBalanceCount;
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
      initialBalanceTotal: initialBalanceTotal,
      initialBalanceCount: initialBalanceCount,
      cashOutMovementsTotal: cashOutMovementsTotal,
      cashOutMovementsCount: cashOutMovementsCount,
      devolutionTotal: devolutionTotal,
      devolutionCount: devolutionCount,
      creditNoteTotal: creditNoteTotal,
      creditNoteCount: creditNoteCount,
      cardByBank: _mergeBankBreakdowns(
        summaries.expand((s) => s.cardByBank),
      ),
      transferByBank: _mergeBankBreakdowns(
        summaries.expand((s) => s.transferByBank),
      ),
    );
  }

  static List<BankBreakdownItemModel> _mergeBankBreakdowns(
    Iterable<BankBreakdownItemModel> items,
  ) {
    final grouped = <String, BankBreakdownItemModel>{};
    for (final item in items) {
      final key = item.aggregationKey;
      final existing = grouped[key];
      if (existing == null) {
        grouped[key] = item;
      } else {
        grouped[key] = BankBreakdownItemModel(
          bankAccountId: existing.bankAccountId ?? item.bankAccountId,
          bankCode: existing.bankCode ?? item.bankCode,
          label: existing.label,
          count: existing.count + item.count,
          total: existing.total + item.total,
        );
      }
    }

    final result = grouped.values.toList();
    result.sort((a, b) {
      final aUnspec = a.label == 'Sin especificar';
      final bUnspec = b.label == 'Sin especificar';
      if (aUnspec && !bUnspec) return 1;
      if (bUnspec && !aUnspec) return -1;
      final byTotal = b.total.compareTo(a.total);
      if (byTotal != 0) return byTotal;
      return a.label.compareTo(b.label);
    });
    return List.unmodifiable(result);
  }
}
