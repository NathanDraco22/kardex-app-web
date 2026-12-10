import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/section_card.dart';
import 'package:kardex_business/kardex_business.dart';

class BranchBreakdownSectionCard extends StatelessWidget {
  const BranchBreakdownSectionCard({
    super.key,
    required this.branches,
  });

  final List<BranchTotalsSummary> branches;

  @override
  Widget build(BuildContext context) {
    if (branches.length <= 1) {
      return const SizedBox.shrink();
    }

    return SectionCard(
      title: 'Desglose por Sucursal (${branches.length})',
      icon: Icons.storefront_rounded,
      color: Colors.indigo.shade700,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < branches.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _BranchBreakdownTile(summary: branches[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _BranchBreakdownTile extends StatelessWidget {
  const _BranchBreakdownTile({required this.summary});

  final BranchTotalsSummary summary;

  @override
  Widget build(BuildContext context) {
    final name = summary.branchName.trim().isEmpty
        ? summary.branchId
        : summary.branchName;

    final Color flowColor;
    if (summary.netCashFlow > 0) {
      flowColor = Colors.teal.shade700;
    } else if (summary.netCashFlow < 0) {
      flowColor = Colors.red.shade700;
    } else {
      flowColor = Colors.grey.shade700;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.indigo.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  size: 18,
                  color: Colors.indigo.shade700,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.invoiceCount} ventas · ${summary.receiptCount} abonos',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: flowColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: flowColor.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Flujo neto',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: flowColor,
                      ),
                    ),
                    Text(
                      NumberFormatter.convertToMoneyLike(summary.netCashFlow),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: flowColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricTile(
                label: 'Ventas (${summary.invoiceCount})',
                value: NumberFormatter.convertToMoneyLike(summary.salesTotal),
                accentColor: Colors.blue.shade700,
              ),
              _MetricTile(
                label: 'Contado',
                value: NumberFormatter.convertToMoneyLike(
                  summary.cashSalesTotal,
                ),
              ),
              _MetricTile(
                label: 'Crédito',
                value: NumberFormatter.convertToMoneyLike(
                  summary.creditSalesTotal,
                ),
              ),
              _MetricTile(
                label: 'Abonos (${summary.receiptCount})',
                value: NumberFormatter.convertToMoneyLike(summary.receiptTotal),
                accentColor: Colors.green.shade700,
              ),
              _MetricTile(
                label: 'Gastos',
                value: NumberFormatter.convertToMoneyLike(
                  summary.expensesTotal,
                ),
                accentColor: Colors.orange.shade800,
              ),
              if (summary.cashInTotal > 0)
                _MetricTile(
                  label: 'Ingresos caja',
                  value: NumberFormatter.convertToMoneyLike(
                    summary.cashInTotal,
                  ),
                  accentColor: Colors.teal.shade700,
                ),
              if (summary.cashOutTotal > 0)
                _MetricTile(
                  label: 'Salidas caja',
                  value: NumberFormatter.convertToMoneyLike(
                    summary.cashOutTotal,
                  ),
                  accentColor: Colors.red.shade700,
                ),
              if (summary.devolutionTotal > 0)
                _MetricTile(
                  label: 'Devoluciones',
                  value: NumberFormatter.convertToMoneyLike(
                    summary.devolutionTotal,
                  ),
                  accentColor: Colors.red.shade700,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    this.accentColor,
  });

  final String label;
  final String value;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: accentColor ?? Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
