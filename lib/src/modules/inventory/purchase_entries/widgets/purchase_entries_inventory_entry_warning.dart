import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/gates/gates.dart';

/// Advertencia conservadora para 7.2: la "Entrada de Inventario" sigue
/// disponible, pero no debe registrar la misma factura que una compra.
class PurchaseEntriesInventoryEntryWarning extends StatelessWidget {
  const PurchaseEntriesInventoryEntryWarning({super.key});

  @override
  Widget build(BuildContext context) {
    return Gate(
      filters: const [PurchaseEntriesGateFilter()],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: Colors.amber,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'El módulo de compras está activo: registra las facturas de proveedor en '
                  '"Entradas por Compra". Esta pantalla sigue disponible para otras '
                  'recepciones de inventario, pero no debe usarse para la misma factura.',
                  style: TextStyle(fontSize: 12, height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
