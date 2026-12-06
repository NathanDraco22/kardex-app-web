import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Barra de filtros para la consulta histórica de movimientos de caja,
/// alineada al diseño por filas de Ventas por Producto.
class CashMovementsFilterBar extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final CashMovementType? selectedType;
  final UserInDb? selectedUser;
  final bool canFilterByUser;
  final ValueChanged<DateTime> onStartDateChanged;
  final ValueChanged<DateTime> onEndDateChanged;
  final ValueChanged<CashMovementType?> onTypeChanged;
  final ValueChanged<UserInDb?> onUserChanged;
  final VoidCallback onRefresh;
  final VoidCallback onCreateMovement;

  const CashMovementsFilterBar({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.selectedType,
    required this.selectedUser,
    required this.canFilterByUser,
    required this.onStartDateChanged,
    required this.onEndDateChanged,
    required this.onTypeChanged,
    required this.onUserChanged,
    required this.onRefresh,
    required this.onCreateMovement,
  });

  Widget _buildTypeFilter() {
    return SegmentedButton<CashMovementType?>(
      segments: const [
        ButtonSegment<CashMovementType?>(
          value: null,
          label: Text('Todos'),
        ),
        ButtonSegment<CashMovementType?>(
          value: CashMovementType.inMovement,
          label: Text('Entradas'),
          icon: Icon(Icons.arrow_downward_rounded, size: 16),
        ),
        ButtonSegment<CashMovementType?>(
          value: CashMovementType.outMovement,
          label: Text('Salidas'),
          icon: Icon(Icons.arrow_upward_rounded, size: 16),
        ),
      ],
      selected: {selectedType},
      onSelectionChanged: (selection) => onTypeChanged(selection.first),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: AppThemeTokens.borderRadiusLg,
        side: const BorderSide(color: AppThemeTokens.borderLight),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: DatePickerListTile(
                        key: ValueKey('start_$startDate'),
                        defaultDate: startDate,
                        title: 'Fecha Inicio',
                        onSelected: onStartDateChanged,
                      ),
                    ),
                    const VerticalDivider(),
                    Expanded(
                      child: DatePickerListTile(
                        key: ValueKey('end_$endDate'),
                        defaultDate: endDate,
                        title: 'Fecha Fin',
                        onSelected: onEndDateChanged,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (canFilterByUser)
                    UserDropdownSelector(
                      width: 280,
                      selectedUser: selectedUser,
                      allOptionText: 'Todos los Usuarios',
                      onChanged: onUserChanged,
                    ),
                  _buildTypeFilter(),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PrimaryMenuButton(
                    onPressed: onCreateMovement,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Nuevo movimiento'),
                  ),
                  SecondaryMenuButton(
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Recargar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
