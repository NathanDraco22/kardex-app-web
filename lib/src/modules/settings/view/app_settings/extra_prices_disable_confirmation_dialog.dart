import 'package:material_ui/material_ui.dart';

/// Confirmación fuerte para desactivar los precios extra.
///
/// La feature está pensada para activarse y mantenerse encendida. Si se
/// desactiva, las líneas existentes con Precio 5/6 pueden quedar en un estado
/// inconsistente; este diálogo obliga a reconocerlo antes de continuar.
Future<bool?> showExtraPricesDisableConfirmationDialog(
  BuildContext context,
) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const _ExtraPricesDisableConfirmationDialog(),
  );
}

class _ExtraPricesDisableConfirmationDialog extends StatefulWidget {
  const _ExtraPricesDisableConfirmationDialog();

  @override
  State<_ExtraPricesDisableConfirmationDialog> createState() =>
      _ExtraPricesDisableConfirmationDialogState();
}

class _ExtraPricesDisableConfirmationDialogState
    extends State<_ExtraPricesDisableConfirmationDialog> {
  bool _acknowledged = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: Colors.amber.shade800,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Desactivar Precios Extra',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Esta opción está pensada para mantenerse encendida',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.normal,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Los precios 5 y 6 no se borran, pero las cotizaciones, '
                      'pedidos y ventas que ya los usan pueden quedar en un '
                      'estado inconsistente: la pantalla puede mostrar un nivel '
                      'de precio y el documento conservar otro.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: Colors.amber.shade900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Si la desactivas, revisa manualmente las líneas que usen '
                      'Precio 5 o Precio 6 antes de volver a editarlas o cobrarlas.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: _acknowledged,
                onChanged: (value) =>
                    setState(() => _acknowledged = value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Entiendo que las líneas existentes con Precio 5/6 pueden '
                  'quedar inconsistentes y que debo revisarlas.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _acknowledged
              ? () => Navigator.of(context).pop(true)
              : null,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
          ),
          child: const Text('Desactivar de todos modos'),
        ),
      ],
    );
  }
}
