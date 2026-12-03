import 'package:flutter/services.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/price_level_dropdown_selector.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

Future<List<PriceCondition>?> showPriceConditionsEditor(
  BuildContext context, {
  required List<PriceCondition> initialConditions,
  required String defaultUnitName,
  required int defaultUnitFactor,
}) {
  return showDialog<List<PriceCondition>>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PriceConditionsEditorDialog(
      initialConditions: initialConditions,
      defaultUnitName: defaultUnitName,
      defaultUnitFactor: defaultUnitFactor,
    ),
  );
}

class _PriceConditionsEditorDialog extends StatefulWidget {
  const _PriceConditionsEditorDialog({
    required this.initialConditions,
    required this.defaultUnitName,
    required this.defaultUnitFactor,
  });

  final List<PriceCondition> initialConditions;
  final String defaultUnitName;
  final int defaultUnitFactor;

  @override
  State<_PriceConditionsEditorDialog> createState() =>
      _PriceConditionsEditorDialogState();
}

class _PriceConditionsEditorDialogState
    extends State<_PriceConditionsEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  int _selectedPriceLevel = 2;
  String? _duplicateError;
  late List<PriceCondition> _conditions;
  late final AppSettingsPolicy _policy;

  String get _unitLabel {
    final trimmed = widget.defaultUnitName.trim();
    return trimmed.isEmpty ? 'Unidad base' : trimmed;
  }

  @override
  void initState() {
    super.initState();
    _policy = getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>().policy
        : const AppSettingsPolicy();
    // Se conservan las condiciones ocultas (niveles 5/6) al guardar; solo se
    // limitan las opciones visibles del dropdown.
    _conditions = PriceConditionPolicy.normalize(widget.initialConditions);
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _addCondition() {
    setState(() => _duplicateError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedQty =
        double.tryParse(_qtyController.text.trim().replaceAll(',', '.')) ?? 0.0;
    if (parsedQty <= 0) return;

    PriceCondition? duplicate;
    for (final condition in _conditions) {
      if ((condition.minQuantity - parsedQty).abs() <= 1e-9) {
        duplicate = condition;
        break;
      }
    }
    if (duplicate != null) {
      final isHidden = duplicate.priceLevel > _policy.maxPriceLevel;
      setState(() {
        _duplicateError = isHidden
            ? 'Ya existe una condición oculta para '
                  '${UnitConversionTool.formatQuantity(parsedQty)} $_unitLabel. '
                  'Reactiva los Precios Extra para editarla.'
            : 'Ya existe una condición para '
                  '${UnitConversionTool.formatQuantity(parsedQty)} $_unitLabel.';
      });
      return;
    }

    setState(() {
      _conditions = PriceConditionPolicy.normalize([
        ..._conditions,
        PriceCondition(
          minQuantity: parsedQty,
          priceLevel: _selectedPriceLevel,
        ),
      ]);
      _qtyController.clear();
    });
  }

  void _removeCondition(int index) {
    setState(() {
      _conditions = List<PriceCondition>.of(_conditions)..removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final allowDecimals = widget.defaultUnitFactor > 1;
    final visibleConditions = <({int index, PriceCondition condition})>[
      for (var index = 0; index < _conditions.length; index++)
        if (_conditions[index].priceLevel <= _policy.maxPriceLevel)
          (index: index, condition: _conditions[index]),
    ];
    return AlertDialog(
      title: const Text('Condiciones de Precios'),
      constraints: const BoxConstraints(maxWidth: 480),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Unidad de referencia (por defecto): $_unitLabel',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _qtyController,
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: allowDecimals,
                      ),
                      inputFormatters: [
                        if (allowDecimals)
                          const DecimalTextInputFormatter()
                        else
                          FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'Cuando se compre la cantidad de:',
                        hintText: allowDecimals ? 'Ej. 30 o 12.5' : 'Ej. 30',
                        suffixText: _unitLabel,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Ingresa una cantidad';
                        final parsed =
                            double.tryParse(text.replaceAll(',', '.')) ?? 0.0;
                        if (parsed <= 0) return 'Debe ser mayor a 0';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    PriceLevelDropdown(
                      title: 'Usar el precio',
                      value: _selectedPriceLevel,
                      maxLevel: _policy.maxPriceLevel,
                      onChanged: (level) {
                        setState(() => _selectedPriceLevel = level);
                      },
                    ),
                    if (_duplicateError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _duplicateError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _addCondition,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Agregar condición'),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 24),
              if (visibleConditions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _conditions.isEmpty
                        ? 'No hay condiciones configuradas.'
                        : 'No hay condiciones visibles. Las condiciones de '
                              'niveles ocultos se conservan al guardar.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: visibleConditions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, position) {
                    final entry = visibleConditions[position];
                    final condition = entry.condition;
                    final qtyText = UnitConversionTool.formatQuantity(
                      condition.minQuantity,
                    );
                    return Material(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      child: ListTile(
                        dense: true,
                        leading: const Icon(Icons.price_change_outlined),
                        title: Text(
                          'Desde $qtyText $_unitLabel → '
                          '${_policy.priceLabelFor(condition.priceLevel)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _removeCondition(entry.index),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _conditions),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
