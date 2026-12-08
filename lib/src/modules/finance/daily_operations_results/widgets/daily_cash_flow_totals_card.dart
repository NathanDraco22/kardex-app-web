import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/bank_breakdown_sublist.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/section_card.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/summary_row_item.dart';
import 'package:kardex_app_front/src/tools/bank_breakdown_helper.dart';
import 'package:kardex_business/kardex_business.dart';

class DailyCashFlowTotalsCard extends StatelessWidget {
  final TotalsResult result;

  const DailyCashFlowTotalsCard({super.key, required this.result});

  bool _resolveUseBankAccounts(BuildContext context) {
    try {
      return context.read<AppSettingsCubit>().policy.useBankAccounts;
    } catch (_) {
      if (getIt.isRegistered<AppSettingsCubit>()) {
        return getIt<AppSettingsCubit>().policy.useBankAccounts;
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final useBankAccounts = _resolveUseBankAccounts(context);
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

    final cardByBank = groupBankPayments([
      ...cardInvoices.map(
        (inv) => (
          bankAccountSnapshot: inv.bankAccountSnapshot,
          bankReference: inv.bankReference,
          amount: inv.total,
        ),
      ),
      ...cardReceipts.map(
        (rec) => (
          bankAccountSnapshot: rec.bankAccountSnapshot,
          bankReference: rec.bankReference,
          amount: rec.total,
        ),
      ),
    ], useBankAccounts: useBankAccounts);
    final transferByBank = groupBankPayments([
      ...transferInvoices.map(
        (inv) => (
          bankAccountSnapshot: inv.bankAccountSnapshot,
          bankReference: inv.bankReference,
          amount: inv.total,
        ),
      ),
      ...transferReceipts.map(
        (rec) => (
          bankAccountSnapshot: rec.bankAccountSnapshot,
          bankReference: rec.bankReference,
          amount: rec.total,
        ),
      ),
    ], useBankAccounts: useBankAccounts);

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
    final openingMovements = CashMovementPolicy.openingBalanceMovements(
      activeMovements,
    );
    final regularMovements = CashMovementPolicy.regularMovements(activeMovements);
    final cashInMovements = regularMovements
        .where((m) => m.type == CashMovementType.inMovement)
        .toList();
    final cashOutMovements = regularMovements
        .where((m) => m.type == CashMovementType.outMovement)
        .toList();
    final totalCashIn = cashInMovements.fold<int>(0, (prev, m) => prev + m.amount);
    final totalCashOut = cashOutMovements.fold<int>(0, (prev, m) => prev + m.amount);
    final totalInitialBalance = CashMovementPolicy.openingBalanceTotal(
      activeMovements,
    );

    // 6. Devoluciones confirmadas (no crédito)
    final devolutionTotal = result.devolutionTotal;
    final devolutionCount = result.devolutionCount;

    // Total General de Flujo de Caja (neto con movimientos de caja,
    // saldo inicial y devoluciones)
    final totalIngresos = totalTarjetas +
        totalTransferencias +
        totalFacturasContado +
        totalAbonosContado +
        totalInitialBalance +
        totalCashIn -
        totalCashOut -
        devolutionTotal;

    return SectionCard(
      title: "Flujo de Caja",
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
            icon: Icons.savings_rounded,
            title: "Saldo Inicial",
            subtitle: "${openingMovements.length} movimientos",
            total: totalInitialBalance,
            totalColor: totalInitialBalance > 0
                ? Colors.green.shade700
                : Colors.black87,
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
            icon: Icons.assignment_return_rounded,
            title: "Devoluciones",
            subtitle: "$devolutionCount devoluciones",
            total: -devolutionTotal,
            totalColor: devolutionTotal > 0 ? Colors.red.shade700 : Colors.black87,
          ),
          SummaryRowItem(
            icon: Icons.savings_rounded,
            title: "Total General",
            subtitle: "Total neto de caja",
            total: totalIngresos,
            totalColor: Colors.purple.shade800,
            isDestacado: true,
          ),
        ],
      ),
    );
  }
}
