part of '../purchase_entry_detail_web_screen.dart';

class _DetailHeaderSection extends StatelessWidget {
  const _DetailHeaderSection({required this.entry});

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

    return Row(
      children: [
        SizedBox(
          width: 380,
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TitleTextField(
                          title: 'Sucursal',
                          initialValue: _branchName(),
                          readOnly: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TitleTextField(
                          title: 'Fecha Doc',
                          initialValue: DateTimeTool.formatddMMyy(docDate),
                          readOnly: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TitleTextField(
                    title: 'Proveedor',
                    initialValue: entry.supplierName,
                    readOnly: true,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TitleTextField(
                          title: 'N° Factura',
                          initialValue: entry.supplierDocNumber.isEmpty
                              ? '—'
                              : entry.supplierDocNumber,
                          readOnly: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TitleTextField(
                          title: 'Tipo de pago',
                          initialValue:
                              purchasePaymentTypeLabel(entry.paymentType),
                          readOnly: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TitleTextField(
                    title: 'Creado por',
                    initialValue:
                        '${entry.createdBy.name} · ${DateTimeTool.formatddMMyy(createdAt)}',
                    readOnly: true,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Compra ${entry.docNumber}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            PurchaseEntryStatusChip(status: entry.status),
                          ],
                        ),
                      ),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: PurchaseEntryActions(entry: entry),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _FlagChip(
                        icon: entry.useKardex
                            ? Icons.account_balance_outlined
                            : Icons.bolt_outlined,
                        label: entry.useKardex ? 'Kárdex' : 'Directo',
                        color: entry.useKardex
                            ? Colors.indigo.shade700
                            : Colors.orange.shade800,
                      ),
                      _FlagChip(
                        icon: Icons.receipt_long_outlined,
                        label: entry.registerAsExpense
                            ? 'Gastos / CxP'
                            : 'Sin gasto',
                        color: entry.registerAsExpense
                            ? Colors.teal.shade700
                            : Colors.grey.shade700,
                      ),
                      if (entry.expenseId != null)
                        _FlagChip(
                          icon: Icons.link_rounded,
                          label:
                              'Gasto ${entry.expenseId!.substring(0, entry.expenseId!.length < 8 ? entry.expenseId!.length : 8)}',
                          color: Colors.green.shade800,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: TitleTextField(
                              title: 'Observaciones',
                              maxLines: 2,
                              initialValue: entry.observations.isEmpty
                                  ? 'Sin observaciones'
                                  : entry.observations,
                              readOnly: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: _StatusPanel(entry: entry),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FlagChip extends StatelessWidget {
  const _FlagChip({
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

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.entry});

  final PurchaseEntryInDb entry;

  @override
  Widget build(BuildContext context) {
    return switch (entry.status) {
      PurchaseEntryStatus.pending => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Colors.amber.shade900,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Pendiente de revisión',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Cualquier usuario con acceso al módulo puede aprobarla o cancelarla.',
                style: TextStyle(fontSize: 10.5, color: Colors.brown.shade700),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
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
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade800),
            ),
          ],
        ],
      ),
    );
  }
}
