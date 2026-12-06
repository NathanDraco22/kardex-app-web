import 'package:intl/intl.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Listado detallado de movimientos de caja con acciones de imprimir y anular.
class CashMovementsListView extends StatelessWidget {
  final List<ShiftCashMovementInDb> movements;
  final bool Function(ShiftCashMovementInDb movement) canDeleteMovement;
  final ValueChanged<ShiftCashMovementInDb> onPrintMovement;
  final ValueChanged<ShiftCashMovementInDb> onDeleteMovement;

  const CashMovementsListView({
    super.key,
    required this.movements,
    required this.canDeleteMovement,
    required this.onPrintMovement,
    required this.onDeleteMovement,
  });

  @override
  Widget build(BuildContext context) {
    if (movements.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.swap_vert_rounded,
                size: 48,
                color: AppThemeTokens.neutral,
              ),
              SizedBox(height: 12),
              Text(
                'No hay movimientos de caja en el rango seleccionado',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final dateFormat = DateFormat('dd/MM/yyyy hh:mm a');
    final opening = CashMovementPolicy.openingBalanceMovements(movements);
    final regular = CashMovementPolicy.regularMovements(movements);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
      children: [
        if (opening.isNotEmpty) ...[
          _SectionHeader(label: 'Saldo Inicial', count: opening.length),
          for (final movement in opening) ...[
            _buildMovementCard(context, movement, dateFormat),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
        ],
        if (regular.isNotEmpty) ...[
          _SectionHeader(label: 'Movimientos de caja', count: regular.length),
          for (final movement in regular) ...[
            _buildMovementCard(context, movement, dateFormat),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _buildMovementCard(
    BuildContext context,
    ShiftCashMovementInDb movement,
    DateFormat dateFormat,
  ) {
    final isIn = movement.type == CashMovementType.inMovement;
    final accent = isIn ? AppThemeTokens.success : AppThemeTokens.danger;
    final canDelete = canDeleteMovement(movement);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppThemeTokens.borderRadiusMd,
        side: const BorderSide(color: AppThemeTokens.borderLight),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: AppThemeTokens.borderRadiusSm,
              ),
              child: Icon(
                isIn
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        movement.docNumber.isNotEmpty
                            ? '#${movement.docNumber}'
                            : 'Sin folio',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      _Badge(
                        label: isIn ? 'Entrada' : 'Salida',
                        color: accent,
                      ),
                      if (CashMovementPolicy.hasShift(movement.shiftId))
                        const _Badge(
                          label: 'Con turno',
                          color: AppThemeTokens.info,
                        ),
                      if (movement.registerAsExpense)
                        const _Badge(
                          label: 'Gasto',
                          color: AppThemeTokens.warning,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    movement.reason,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (movement.expenseCategory != null &&
                      movement.expenseCategory!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Categoría: ${movement.expenseCategory!}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppThemeTokens.neutral,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${dateFormat.format(movement.createdAt)} • ${movement.createdBy.name}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppThemeTokens.neutral,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIn ? "+" : "-"}${NumberFormatter.convertToMoneyLike(movement.amount)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Imprimir comprobante',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onPrintMovement(movement),
                      icon: const Icon(Icons.print_outlined, size: 19),
                    ),
                    if (canDelete)
                      IconButton(
                        tooltip: 'Anular movimiento',
                        visualDensity: VisualDensity.compact,
                        color: AppThemeTokens.danger,
                        onPressed: () => onDeleteMovement(movement),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final int count;

  const _SectionHeader({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
              color: AppThemeTokens.surfaceLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppThemeTokens.borderLight),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppThemeTokens.neutral,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
