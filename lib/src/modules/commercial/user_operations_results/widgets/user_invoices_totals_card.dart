import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/section_card.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/summary_row_item.dart';
import 'package:kardex_business/kardex_business.dart';

class UserInvoicesTotalsCard extends StatelessWidget {
  final TotalsResult result;
  final bool showProfit;

  const UserInvoicesTotalsCard({
    super.key,
    required this.result,
    this.showProfit = false,
  });

  @override
  Widget build(BuildContext context) {
    final activeInvoices = result.invoices.where((e) => e.paymentType != 'mixed').toList();
    final int totalGeneral = activeInvoices.fold<int>(0, (prev, element) => prev + element.total);
    final int totalCost = activeInvoices.fold<int>(0, (prev, element) => prev + element.totalCost);
    final int utilidadGeneral = totalGeneral - totalCost;

    return SectionCard(
      title: "Facturas (Ventas del Día)",
      icon: Icons.point_of_sale_rounded,
      color: Colors.blue.shade700,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (activeInvoices.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                "No hay facturas registradas en este día.",
                style: TextStyle(color: Colors.grey, fontSize: 15),
                textAlign: TextAlign.center,
              ),
            ),
          for (final invoice in activeInvoices)
            SummaryRowItem(
              icon: Icons.description_rounded,
              title: invoice.displayPaymentType,
              subtitle: "${invoice.count} documentos",
              total: invoice.total,
              cost: showProfit ? invoice.totalCost : null,
              utility: showProfit ? (invoice.total - invoice.totalCost) : null,
              totalColor: Colors.black87,
            ),
          SummaryRowItem(
            icon: Icons.insert_chart_rounded,
            title: "Total General",
            subtitle: "Resumen de ventas del día",
            total: totalGeneral,
            cost: showProfit ? totalCost : null,
            utility: showProfit ? utilidadGeneral : null,
            totalColor: Colors.blue.shade800,
            isDestacado: true,
          ),
        ],
      ),
    );
  }
}
