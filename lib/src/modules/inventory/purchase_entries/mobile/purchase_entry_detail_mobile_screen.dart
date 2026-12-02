import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_actions.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_item_cards.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_list_tile.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_status_chip.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/title_label.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryDetailMobileScreen extends StatelessWidget {
  const PurchaseEntryDetailMobileScreen({super.key, required this.entry});

  final PurchaseEntryInDb entry;

  String _branchName() {
    try {
      return getIt<AuthCubit>().getBranchById(entry.branchId).name;
    } catch (_) {
      return entry.branchId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final docDate = DateTime.fromMillisecondsSinceEpoch(entry.docDate);
    final createdAt = DateTime.fromMillisecondsSinceEpoch(entry.createdAt);

    return Scaffold(
      appBar: AppBar(
        title: Text('Compra ${entry.docNumber}'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      bottomNavigationBar: _DetailBottomAppBar(entry: entry),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Compra ${entry.docNumber}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      PurchaseEntryStatusChip(status: entry.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MobileDetailPill(
                          label: 'Sucursal',
                          value: _branchName(),
                          icon: Icons.storefront_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MobileDetailPill(
                          label: 'Fecha Doc',
                          value: DateTimeTool.formatddMMyy(docDate),
                          icon: Icons.event_note_rounded,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _MobileDetailPill(
                    label: 'Proveedor',
                    value: entry.supplierName,
                    icon: Icons.local_shipping_outlined,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _MobileDetailPill(
                          label: 'N° Factura',
                          value: entry.supplierDocNumber.isEmpty
                              ? '—'
                              : entry.supplierDocNumber,
                          icon: Icons.receipt_outlined,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MobileDetailPill(
                          label: 'Tipo de pago',
                          value: purchasePaymentTypeLabel(entry.paymentType),
                          icon: Icons.payments_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _MobileDetailPill(
                    label: 'Creado por',
                    value:
                        '${entry.createdBy.name} · ${DateTimeTool.formatddMMyy(createdAt)}',
                    icon: Icons.person_outline_rounded,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _FlagPill(
                        icon: entry.useKardex
                            ? Icons.account_balance_outlined
                            : Icons.bolt_outlined,
                        label: entry.useKardex ? 'Kárdex' : 'Directo',
                        color: entry.useKardex
                            ? Colors.indigo.shade700
                            : Colors.orange.shade800,
                      ),
                      _FlagPill(
                        icon: Icons.receipt_long_outlined,
                        label: entry.registerAsExpense
                            ? 'Gastos / CxP'
                            : 'Sin gasto',
                        color: entry.registerAsExpense
                            ? Colors.teal.shade700
                            : Colors.grey.shade700,
                      ),
                      if (entry.expenseId != null)
                        _FlagPill(
                          icon: Icons.link_rounded,
                          label: 'Gasto registrado',
                          color: Colors.green.shade800,
                        ),
                    ],
                  ),
                  if (entry.observations.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Observaciones',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.observations,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  _MobileStatusPanel(entry: entry),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (entry.items.isEmpty)
            const Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('La compra no tiene productos.')),
              ),
            )
          else
            PurchaseEntryItemCards(entry: entry),
          if (entry.status == PurchaseEntryStatus.pending) ...[
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: PurchaseEntryActions(entry: entry, compact: true),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MobileDetailPill extends StatelessWidget {
  const _MobileDetailPill({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppThemeTokens.neutral),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppThemeTokens.neutral,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlagPill extends StatelessWidget {
  const _FlagPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileStatusPanel extends StatelessWidget {
  const _MobileStatusPanel({required this.entry});

  final PurchaseEntryInDb entry;

  @override
  Widget build(BuildContext context) {
    return switch (entry.status) {
      PurchaseEntryStatus.pending => Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: Colors.amber.shade900,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Pendiente de revisión. Cualquier usuario con acceso al módulo '
                  'puede aprobarla o cancelarla.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.brown.shade800,
                  ),
                ),
              ),
            ],
          ),
        ),
      PurchaseEntryStatus.approved => _ResultPanel(
          color: AppThemeTokens.success,
          icon: Icons.check_circle_rounded,
          title: 'Aprobado por: ${entry.approvedBy?.name ?? '—'}',
          date: entry.approvedAt,
          lines: [
            'Kárdex: ${entry.useKardex ? 'Sí' : 'No'} · '
                'Gasto/CxP: ${entry.registerAsExpense ? 'Sí' : 'No'}',
          ],
        ),
      PurchaseEntryStatus.cancelled => _ResultPanel(
          color: AppThemeTokens.danger,
          icon: Icons.cancel_rounded,
          title: 'Cancelado por: ${entry.cancelledBy?.name ?? '—'}',
          date: entry.cancelledAt,
          lines: [
            if ((entry.cancelReason ?? '').isNotEmpty)
              'Motivo: ${entry.cancelReason}',
          ],
        ),
    };
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.color,
    required this.icon,
    required this.title,
    required this.date,
    required this.lines,
  });

  final Color color;
  final IconData icon;
  final String title;
  final int? date;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final parsedDate =
        date == null ? null : DateTime.fromMillisecondsSinceEpoch(date!);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (parsedDate != null) ...[
            const SizedBox(height: 2),
            Text(
              '${DateTimeTool.formatddMMyy(parsedDate)} ${DateTimeTool.formatHHmm(parsedDate)}',
              style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700),
            ),
          ],
          for (final line in lines) ...[
            const SizedBox(height: 2),
            Text(
              line,
              style: TextStyle(fontSize: 10.5, color: Colors.grey.shade800),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailBottomAppBar extends StatelessWidget {
  const _DetailBottomAppBar({required this.entry});

  final PurchaseEntryInDb entry;

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TitleLabel(
                crossAxisAlignment: CrossAxisAlignment.center,
                title: 'Subtotal',
                bigTitle: NumberFormatter.convertToMoneyLike(entry.itemsSubtotal),
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TitleLabel(
                crossAxisAlignment: CrossAxisAlignment.center,
                title: 'Descuentos',
                bigTitle: NumberFormatter.convertToMoneyLike(
                  entry.invoiceDiscountAmount + entry.additionalDiscountAmount,
                ),
                bigTitleColor: Colors.red.shade700,
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: TitleLabel(
                crossAxisAlignment: CrossAxisAlignment.center,
                title: 'Total',
                bigTitle: NumberFormatter.convertToMoneyLike(entry.total),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
