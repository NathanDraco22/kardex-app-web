import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_status_chip.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_business/kardex_business.dart';

String purchasePaymentTypeLabel(PurchasePaymentType type) {
  return switch (type) {
    PurchasePaymentType.cash => 'Contado',
    PurchasePaymentType.credit => 'Crédito',
  };
}

class PurchaseEntryTableHeader extends StatelessWidget {
  const PurchaseEntryTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      color: AppThemeTokens.neutral,
      letterSpacing: 0.2,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: const BoxDecoration(
        color: AppThemeTokens.surfaceLight,
        border: Border(bottom: BorderSide(color: AppThemeTokens.borderLight)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 12, child: Text('NO. COMPRA', style: style)),
          Expanded(flex: 12, child: Text('FECHA', style: style)),
          Expanded(flex: 20, child: Text('PROVEEDOR', style: style)),
          Expanded(flex: 12, child: Text('FACTURA', style: style)),
          Expanded(
            flex: 9,
            child: Text('PAGO', style: style, textAlign: TextAlign.center),
          ),
          Expanded(flex: 11, child: Text('ESTADO', style: style)),
          Expanded(
            flex: 6,
            child: Text('ÍTEMS', style: style, textAlign: TextAlign.center),
          ),
          Expanded(
            flex: 12,
            child: Text('TOTAL', style: style, textAlign: TextAlign.right),
          ),
          SizedBox(width: 28),
        ],
      ),
    );
  }
}

class PurchaseEntryTableRow extends StatelessWidget {
  const PurchaseEntryTableRow({
    super.key,
    required this.entry,
    required this.onTap,
    this.showDivider = true,
    this.index = 0,
  });

  final PurchaseEntrySummaryInDb entry;
  final VoidCallback onTap;
  final bool showDivider;
  final int index;

  @override
  Widget build(BuildContext context) {
    final docDate = DateTime.fromMillisecondsSinceEpoch(entry.docDate);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: RowColorTool.getRowColor(index),
          border: showDivider
              ? const Border(
                  bottom: BorderSide(color: AppThemeTokens.borderLight),
                )
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 12,
              child: Text(
                entry.docNumber,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            Expanded(
              flex: 12,
              child: Text(
                DateTimeTool.formatddMMyy(docDate),
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
              ),
            ),
            Expanded(
              flex: 20,
              child: Text(
                entry.supplierName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
              ),
            ),
            Expanded(
              flex: 12,
              child: Text(
                entry.supplierDocNumber.isEmpty ? '—' : entry.supplierDocNumber,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
              ),
            ),
            Expanded(
              flex: 9,
              child: Center(
                child: Text(
                  purchasePaymentTypeLabel(entry.paymentType),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 11,
              child: Align(
                alignment: Alignment.centerLeft,
                child: PurchaseEntryStatusChip(status: entry.status),
              ),
            ),
            Expanded(
              flex: 6,
              child: Text(
                entry.itemsCount.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              flex: 12,
              child: Text(
                NumberFormatter.convertToMoneyLike(entry.total),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(
              width: 28,
              child: Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppThemeTokens.neutral,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PurchaseEntryCardTile extends StatelessWidget {
  const PurchaseEntryCardTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.index = 0,
  });

  final PurchaseEntrySummaryInDb entry;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final docDate = DateTime.fromMillisecondsSinceEpoch(entry.docDate);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        color: RowColorTool.getRowColor(index),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.docNumber,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                PurchaseEntryStatusChip(status: entry.status),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 12,
                  color: AppThemeTokens.neutral,
                ),
                const SizedBox(width: 4),
                Text(
                  DateTimeTool.formatddMMyy(docDate),
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.storefront_outlined,
                  size: 13,
                  color: AppThemeTokens.neutral,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    entry.supplierName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ListInfoPill(
                    label: 'Factura',
                    value: entry.supplierDocNumber.isEmpty
                        ? '—'
                        : entry.supplierDocNumber,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ListInfoPill(
                    label: 'Pago',
                    value: purchasePaymentTypeLabel(entry.paymentType),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ListInfoPill(
                    label: 'Ítems',
                    value: entry.itemsCount.toString(),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                NumberFormatter.convertToMoneyLike(entry.total),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListInfoPill extends StatelessWidget {
  const _ListInfoPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppThemeTokens.neutral,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }
}
