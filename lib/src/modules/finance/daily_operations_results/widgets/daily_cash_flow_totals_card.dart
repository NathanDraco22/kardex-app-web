import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/bank_breakdown_sublist.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/section_card.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/summary_row_item.dart';
import 'package:kardex_app_front/src/tools/bank_breakdown_helper.dart';
import 'package:kardex_business/kardex_business.dart';

class DailyCashFlowTotalsCard extends StatelessWidget {
  final TotalsResult result;

  const DailyCashFlowTotalsCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final activeInvoices = result.detailInvoices.where((inv) => !inv.isCancelled);
    final activeReceipts = result.detailReceipts.where((rec) => !rec.isCancelled);

    // 1. Tarjetas
    final cardInvoices = activeInvoices.where((inv) => inv.paymentType == PaymentType.card);
    final cardReceipts = activeReceipts.where((rec) => rec.paymentMethod == PaymentMethod.card);
    final totalTarjetas = cardInvoices.fold<int>(0, (prev, inv) => prev + inv.total) +
        cardReceipts.fold<int>(0, (prev, rec) => prev + rec.total);
    final countTarjetas = cardInvoices.length + cardReceipts.length;

    // 2. Transferencias
    final transferInvoices = activeInvoices.where((inv) => inv.paymentType == PaymentType.transfer);
    final transferReceipts = activeReceipts.where((rec) => rec.paymentMethod == PaymentMethod.transfer);
    final totalTransferencias = transferInvoices.fold<int>(0, (prev, inv) => prev + inv.total) +
        transferReceipts.fold<int>(0, (prev, rec) => prev + rec.total);
    final countTransferencias = transferInvoices.length + transferReceipts.length;

    final cardByBank = groupReferencesByBank([
      ...cardInvoices.map((inv) => (bankReference: inv.bankReference, amount: inv.total)),
      ...cardReceipts.map((rec) => (bankReference: rec.bankReference, amount: rec.total)),
    ]);
    final transferByBank = groupReferencesByBank([
      ...transferInvoices.map((inv) => (bankReference: inv.bankReference, amount: inv.total)),
      ...transferReceipts.map((rec) => (bankReference: rec.bankReference, amount: rec.total)),
    ]);

    // 3. Facturas Contado (Efectivo)
    final cashInvoices = activeInvoices.where((inv) => inv.paymentType == PaymentType.cash);
    final totalFacturasContado = cashInvoices.fold<int>(0, (prev, inv) => prev + inv.total);
    final countFacturasContado = cashInvoices.length;

    // 4. Abonos Contado (Efectivo)
    final cashReceipts = activeReceipts.where((rec) => rec.paymentMethod == PaymentMethod.cash);
    final totalAbonosContado = cashReceipts.fold<int>(0, (prev, rec) => prev + rec.total);
    final countAbonosContado = cashReceipts.length;

    // 5. Movimientos de Caja (Entradas y Salidas de Efectivo)
    final activeMovements = result.shiftCashMovements.where((m) => !m.isDeleted).toList();
    final cashInMovements = activeMovements.where((m) => m.type == CashMovementType.inMovement);
    final cashOutMovements = activeMovements.where((m) => m.type == CashMovementType.outMovement);
    final totalCashIn = cashInMovements.fold<int>(0, (prev, m) => prev + m.amount);
    final totalCashOut = cashOutMovements.fold<int>(0, (prev, m) => prev + m.amount);

    // Total General de Ingresos (neto con movimientos de caja)
    final totalIngresos = totalTarjetas +
        totalTransferencias +
        totalFacturasContado +
        totalAbonosContado +
        totalCashIn -
        totalCashOut;

    return SectionCard(
      title: "Ingresos (Flujo de Caja)",
      icon: Icons.account_balance_wallet_rounded,
      color: Colors.purple.shade700,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SummaryRowItem(
            icon: Icons.credit_card_rounded,
            title: "Tarjetas",
            subtitle: "$countTarjetas movimientos",
            total: totalTarjetas,
            totalColor: Colors.black87,
          ),
          if (cardByBank.isNotEmpty) BankBreakdownSublist(entries: cardByBank),
          SummaryRowItem(
            icon: Icons.account_balance_rounded,
            title: "Transferencias",
            subtitle: "$countTransferencias movimientos",
            total: totalTransferencias,
            totalColor: Colors.black87,
          ),
          if (transferByBank.isNotEmpty) BankBreakdownSublist(entries: transferByBank),
          SummaryRowItem(
            icon: Icons.point_of_sale_rounded,
            title: "Facturas Contado (Efectivo)",
            subtitle: "$countFacturasContado movimientos",
            total: totalFacturasContado,
            totalColor: Colors.black87,
          ),
          SummaryRowItem(
            icon: Icons.receipt_long_rounded,
            title: "Abonos Contado (Efectivo)",
            subtitle: "$countAbonosContado movimientos",
            total: totalAbonosContado,
            totalColor: Colors.black87,
          ),
          SummaryRowItem(
            icon: Icons.move_to_inbox_rounded,
            title: "Entradas de Caja",
            subtitle: "${cashInMovements.length} movimientos",
            total: totalCashIn,
            totalColor: Colors.green.shade700,
          ),
          SummaryRowItem(
            icon: Icons.outbox_rounded,
            title: "Salidas de Caja",
            subtitle: "${cashOutMovements.length} movimientos",
            total: -totalCashOut,
            totalColor: totalCashOut > 0 ? Colors.red.shade700 : Colors.black87,
          ),
          SummaryRowItem(
            icon: Icons.savings_rounded,
            title: "Total General",
            subtitle: "Total ingresos netos de caja",
            total: totalIngresos,
            totalColor: Colors.purple.shade800,
            isDestacado: true,
          ),
        ],
      ),
    );
  }
}
