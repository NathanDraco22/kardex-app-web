import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

/// Barra inferior del modal de selección de variantes con totales en vivo
/// y acciones de confirmación/cancelación.
class VariantSelectionSummaryBar extends StatelessWidget {
  const VariantSelectionSummaryBar({
    super.key,
    required this.selectedVariantsCount,
    required this.totalUnits,
    required this.totalAmountCents,
    required this.onCancel,
    required this.onConfirm,
    this.confirmLabel = 'Agregar',
  });

  final int selectedVariantsCount;
  final int totalUnits;
  final int totalAmountCents;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasSelection = totalUnits > 0;
    final totalDisplay = NumberFormatter.convertToMoneyLike(totalAmountCents);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant),
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hasSelection
                    ? '$selectedVariantsCount variante(s) · $totalUnits unidad(es)'
                    : 'Ingresa cantidades mayores a 0',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: hasSelection
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              if (hasSelection && totalAmountCents > 0)
                Text(
                  'Total estimado: $totalDisplay',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: onCancel,
                child: const Text('Cancelar'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: hasSelection ? onConfirm : null,
                icon: const Icon(Icons.check, size: 18),
                label: Text(
                  hasSelection ? '$confirmLabel ($totalUnits)' : confirmLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
