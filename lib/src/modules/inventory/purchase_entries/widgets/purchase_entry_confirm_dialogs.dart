import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/custom_slider.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryApproveResult {
  const PurchaseEntryApproveResult({
    required this.useKardex,
    required this.registerAsExpense,
  });

  final bool useKardex;
  final bool registerAsExpense;
}

Future<PurchaseEntryApproveResult?> showApprovePurchaseEntryDialog(
  BuildContext context, {
  required PurchaseEntryInDb entry,
}) {
  return showDialog<PurchaseEntryApproveResult>(
    context: context,
    builder: (_) => _ApprovePurchaseEntryDialog(entry: entry),
  );
}

Future<String?> showCancelPurchaseEntryDialog(
  BuildContext context, {
  required PurchaseEntryInDb entry,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _CancelPurchaseEntryDialog(entry: entry),
  );
}

class _ApprovePurchaseEntryDialog extends StatefulWidget {
  const _ApprovePurchaseEntryDialog({required this.entry});

  final PurchaseEntryInDb entry;

  @override
  State<_ApprovePurchaseEntryDialog> createState() =>
      _ApprovePurchaseEntryDialogState();
}

class _ApprovePurchaseEntryDialogState
    extends State<_ApprovePurchaseEntryDialog> {
  late bool _useKardex;
  late bool _registerAsExpense;

  @override
  void initState() {
    super.initState();
    _useKardex = widget.entry.useKardex;
    _registerAsExpense = widget.entry.registerAsExpense;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.verified_outlined,
        color: AppThemeTokens.success,
        size: 34,
      ),
      title: const Text('Aprobar compra'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Se aplicará la compra ${widget.entry.docNumber} por '
                '${NumberFormatter.convertToMoneyLike(widget.entry.total)}. '
                'Esta acción actualiza inventario, precios de venta, vencimientos '
                'y gastos según las opciones seleccionadas. No se puede deshacer.',
                style: const TextStyle(fontSize: 13.5, height: 1.4),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: AppThemeTokens.borderRadiusMd,
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text(
                        'Usar Kárdex',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Genera costo promedio ponderado y movimiento de kárdex. '
                        'Apagado usa el flujo directo.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: _useKardex,
                      onChanged: (value) => setState(() => _useKardex = value),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text(
                        'Registrar en Gastos / CxP',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Crea el gasto a proveedor en la misma operación.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: _registerAsExpense,
                      onChanged: (value) =>
                          setState(() => _registerAsExpense = value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              CustomSlider(
                hintText: 'Desliza para Aprobar',
                hintIcon: Icons.verified_outlined,
                sliderColor: AppThemeTokens.success,
                sliderText: 'Aprobar',
                onSubmit: () => Navigator.of(context).pop(
                  PurchaseEntryApproveResult(
                    useKardex: _useKardex,
                    registerAsExpense: _registerAsExpense,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Volver'),
        ),
      ],
    );
  }
}

class _CancelPurchaseEntryDialog extends StatefulWidget {
  const _CancelPurchaseEntryDialog({required this.entry});

  final PurchaseEntryInDb entry;

  @override
  State<_CancelPurchaseEntryDialog> createState() =>
      _CancelPurchaseEntryDialogState();
}

class _CancelPurchaseEntryDialogState
    extends State<_CancelPurchaseEntryDialog> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.cancel_outlined,
        color: AppThemeTokens.danger,
        size: 34,
      ),
      title: const Text('Cancelar compra'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'La compra ${widget.entry.docNumber} quedará cancelada y no podrá '
              'aprobarse. El número de factura del proveedor vuelve a quedar libre.',
              style: const TextStyle(fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reasonController,
              autofocus: true,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Motivo (opcional)',
                hintText: 'Ej. Compra duplicada, error de captura...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Volver'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppThemeTokens.danger,
          ),
          onPressed: () {
            final reason = _reasonController.text.trim();
            Navigator.of(context).pop(reason.isEmpty ? '' : reason);
          },
          icon: const Icon(Icons.cancel_rounded, size: 18),
          label: const Text('Cancelar compra'),
        ),
      ],
    );
  }
}
