import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

/// Pie de totales vertical estilo factura clásica para editor y detalle de compra.
class PurchaseEntryTotalsFooter extends StatelessWidget {
  const PurchaseEntryTotalsFooter({
    super.key,
    required this.productCount,
    required this.itemsSubtotal,
    required this.invoiceDiscountPercent,
    required this.invoiceDiscountAmount,
    required this.additionalDiscountPercent,
    required this.additionalDiscountAmount,
    required this.taxLabel,
    required this.taxAmount,
    required this.total,
  });

  final int productCount;
  final int itemsSubtotal;
  final double invoiceDiscountPercent;
  final int invoiceDiscountAmount;
  final double additionalDiscountPercent;
  final int additionalDiscountAmount;
  final String taxLabel;
  final int taxAmount;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'Productos: $productCount',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Colors.black87,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TotalRow(
                  label: 'Subtotal',
                  value: NumberFormatter.convertToMoneyLike(itemsSubtotal),
                ),
                if (invoiceDiscountPercent > 0)
                  _TotalRow(
                    label:
                        'Desc. factura (${invoiceDiscountPercent.toStringAsFixed(2)}%)',
                    value:
                        '-${NumberFormatter.convertToMoneyLike(invoiceDiscountAmount)}',
                    valueColor: Colors.red.shade700,
                  ),
                if (additionalDiscountPercent > 0)
                  _TotalRow(
                    label:
                        'Desc. adicional (${additionalDiscountPercent.toStringAsFixed(2)}%)',
                    value:
                        '-${NumberFormatter.convertToMoneyLike(additionalDiscountAmount)}',
                    valueColor: Colors.red.shade700,
                  ),
                if (taxAmount > 0)
                  _TotalRow(
                    label: taxLabel,
                    value: '+${NumberFormatter.convertToMoneyLike(taxAmount)}',
                    valueColor: Colors.teal.shade800,
                  ),
                const Divider(height: 10),
                _TotalRow(
                  label: 'Total',
                  value: NumberFormatter.convertToMoneyLike(total),
                  isTotal: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isTotal = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontSize: isTotal ? 15 : 12.5,
      fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
      color: isTotal ? Colors.black87 : Colors.grey.shade700,
    );
    final valueStyle = TextStyle(
      fontSize: isTotal ? 16 : 13,
      fontWeight: isTotal ? FontWeight.w900 : FontWeight.w700,
      color: valueColor ?? Colors.black87,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: labelStyle,
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: valueStyle),
        ],
      ),
    );
  }
}
