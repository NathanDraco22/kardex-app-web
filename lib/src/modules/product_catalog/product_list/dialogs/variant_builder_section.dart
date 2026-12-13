import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/variants/variant_presets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Resultado actual del constructor de variantes para crear un producto padre + hijos.
class VariantBuilderResult {
  final List<String> axes;
  final List<VariantChildInput> variants;
  final int? defaultSalePrice1;
  final String? validationError;

  const VariantBuilderResult({
    required this.axes,
    required this.variants,
    this.defaultSalePrice1,
    this.validationError,
  });

  const VariantBuilderResult.empty()
      : axes = const [],
        variants = const [],
        defaultSalePrice1 = null,
        validationError = 'Define al menos un eje y un valor de variante.';

  bool get isValid =>
      validationError == null && axes.isNotEmpty && variants.isNotEmpty;
}

class _VariantRowDraft {
  _VariantRowDraft({
    required this.attributes,
    required this.combinationKey,
  })  : codeController = TextEditingController(),
        stockController = TextEditingController(),
        costController = TextEditingController(),
        priceController = TextEditingController(),
        codeFocus = FocusNode(),
        stockFocus = FocusNode(),
        costFocus = FocusNode(),
        priceFocus = FocusNode();

  Map<String, String> attributes;
  final String combinationKey;
  final TextEditingController codeController;
  final TextEditingController stockController;
  final TextEditingController costController;
  final TextEditingController priceController;
  final FocusNode codeFocus;
  final FocusNode stockFocus;
  final FocusNode costFocus;
  final FocusNode priceFocus;

  VariantChildInput toVariantChildInput({
    String? overrideCode,
    int? overrideCostCents,
    int? overridePriceCents,
  }) {
    final stock = int.tryParse(stockController.text.trim()) ?? 0;
    final costDouble =
        double.tryParse(costController.text.trim().replaceAll(',', '')) ?? 0.0;
    final priceDouble =
        double.tryParse(priceController.text.trim().replaceAll(',', '')) ?? 0.0;

    return VariantChildInput(
      code: overrideCode ?? codeController.text.trim(),
      variantAttributes: Map<String, String>.unmodifiable(attributes),
      initialQuantity: stock < 0 ? 0 : stock,
      initialCost: overrideCostCents ??
          (costDouble > 0
              ? NumberFormatter.convertFromDoubleToCents(costDouble)
              : 0),
      initialPrice: overridePriceCents ??
          (priceDouble > 0
              ? NumberFormatter.convertFromDoubleToCents(priceDouble)
              : 0),
    );
  }

  void dispose() {
    codeController.dispose();
    stockController.dispose();
    costController.dispose();
    priceController.dispose();
    codeFocus.dispose();
    stockFocus.dispose();
    costFocus.dispose();
    priceFocus.dispose();
  }
}

/// Constructor interactivo de 1 o 2 ejes y combinaciones de variantes.
class VariantBuilderSection extends StatefulWidget {
  const VariantBuilderSection({
    super.key,
    this.availableAttributes = const [],
    required this.onChanged,
    this.parentName = '',
    this.parentCode = '',
    this.initialResult,
  });

  final List<VariantAttributeDefinition> availableAttributes;
  final ValueChanged<VariantBuilderResult> onChanged;
  final String parentName;
  final String parentCode;
  final VariantBuilderResult? initialResult;

  @override
  State<VariantBuilderSection> createState() => _VariantBuilderSectionState();
}

/// Abre un diálogo modal para configurar variantes y devolver el resultado confirmado.
Future<VariantBuilderResult?> showVariantBuilderDialog(
  BuildContext context, {
  required String parentName,
  required String parentCode,
  required List<VariantAttributeDefinition> suggestedAttributes,
  VariantBuilderResult? initialResult,
}) {
  return showDialog<VariantBuilderResult>(
    context: context,
    builder: (dialogContext) => _VariantBuilderDialog(
      parentName: parentName,
      parentCode: parentCode,
      suggestedAttributes: suggestedAttributes,
      initialResult: initialResult,
    ),
  );
}

class _VariantBuilderDialog extends StatefulWidget {
  const _VariantBuilderDialog({
    required this.parentName,
    required this.parentCode,
    required this.suggestedAttributes,
    this.initialResult,
  });

  final String parentName;
  final String parentCode;
  final List<VariantAttributeDefinition> suggestedAttributes;
  final VariantBuilderResult? initialResult;

  @override
  State<_VariantBuilderDialog> createState() => _VariantBuilderDialogState();
}

class _VariantBuilderDialogState extends State<_VariantBuilderDialog> {
  late VariantBuilderResult _result =
      widget.initialResult ?? const VariantBuilderResult.empty();

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(820.0, screenSize.width - 32);

    return AlertDialog(
      title: const Text('Configurar variantes del producto'),
      content: SizedBox(
        width: dialogWidth,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: screenSize.height * 0.75),
          child: SingleChildScrollView(
            child: VariantBuilderSection(
              parentName: widget.parentName,
              parentCode: widget.parentCode,
              availableAttributes: widget.suggestedAttributes,
              initialResult: widget.initialResult,
              onChanged: (result) {
                if (mounted) {
                  setState(() => _result = result);
                }
              },
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('variant_dialog_confirm_btn'),
          onPressed:
              _result.isValid ? () => Navigator.of(context).pop(_result) : null,
          child: const Text('Confirmar variantes'),
        ),
      ],
    );
  }
}

class _VariantBuilderSectionState extends State<VariantBuilderSection> {
  String _axis1Name = '';
  String _axis2Name = '';
  bool _hasSecondAxis = false;

  final List<String> _axis1Values = [];
  final List<String> _axis2Values = [];

  final TextEditingController _axis1ValueController = TextEditingController();
  final TextEditingController _axis2ValueController = TextEditingController();
  final TextEditingController _defaultCostController = TextEditingController();
  final TextEditingController _defaultPriceController = TextEditingController();
  bool _useCustomCodePerVariant = false;
  bool _useSameCostAndPrice = true;

  final Map<String, _VariantRowDraft> _rowsByKey = {};
  List<_VariantRowDraft> _orderedRows = [];
  String? _validationError;
  int _axisResetVersion = 0;

  @override
  void initState() {
    super.initState();
    _restoreInitialResult();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _emitResult();
    });
  }

  void _restoreInitialResult() {
    final initial = widget.initialResult;
    if (initial == null ||
        initial.axes.isEmpty ||
        initial.variants.isEmpty) {
      return;
    }

    _axis1Name = initial.axes[0];
    if (initial.axes.length > 1) {
      _hasSecondAxis = true;
      _axis2Name = initial.axes[1];
    }

    for (final variant in initial.variants) {
      final v1 = variant.variantAttributes[_axis1Name]?.trim();
      if (v1 != null &&
          v1.isNotEmpty &&
          !_axis1Values.any((e) => e.toLowerCase() == v1.toLowerCase())) {
        _axis1Values.add(v1);
      }
      if (_hasSecondAxis) {
        final v2 = variant.variantAttributes[_axis2Name]?.trim();
        if (v2 != null &&
            v2.isNotEmpty &&
            !_axis2Values.any((e) => e.toLowerCase() == v2.toLowerCase())) {
          _axis2Values.add(v2);
        }
      }
    }

    _useCustomCodePerVariant =
        initial.variants.any((v) => v.code.trim().isNotEmpty);

    final distinctCosts =
        initial.variants.map((v) => v.initialCost).toSet();
    final distinctPrices =
        initial.variants.map((v) => v.initialPrice).toSet();
    final allSameCostAndPrice =
        distinctCosts.length <= 1 && distinctPrices.length <= 1;
    _useSameCostAndPrice = allSameCostAndPrice;

    final sharedCost = distinctCosts.length == 1 ? distinctCosts.first : 0;
    if (sharedCost > 0 && allSameCostAndPrice) {
      _defaultCostController.text = NumberFormatter.formatEditableCentsDecimal(
        sharedCost.toDouble(),
        minDecimals: 2,
        maxDecimals: 2,
      );
    }

    final sharedPrice = initial.defaultSalePrice1 ??
        (distinctPrices.length == 1 ? distinctPrices.first : 0);
    if (sharedPrice > 0) {
      _defaultPriceController.text = NumberFormatter.formatEditableCentsDecimal(
        sharedPrice.toDouble(),
        minDecimals: 2,
        maxDecimals: 2,
      );
    }

    _axisResetVersion++;
    _rebuildCombinations();

    for (final variant in initial.variants) {
      final key = ProductVariantPolicy.combinationKey(variant.variantAttributes);
      final row = _rowsByKey[key];
      if (row == null) continue;
      if (variant.code.isNotEmpty) {
        row.codeController.text = variant.code;
      }
      if (variant.initialQuantity > 0) {
        row.stockController.text = variant.initialQuantity.toString();
      }
      if (variant.initialCost > 0) {
        row.costController.text = NumberFormatter.formatEditableCentsDecimal(
          variant.initialCost.toDouble(),
          minDecimals: 2,
          maxDecimals: 2,
        );
      }
      if (variant.initialPrice > 0) {
        row.priceController.text = NumberFormatter.formatEditableCentsDecimal(
          variant.initialPrice.toDouble(),
          minDecimals: 2,
          maxDecimals: 2,
        );
      }
    }
  }

  void _applyPreset(VariantAxisPreset preset) {
    if (preset.attributes.isEmpty) return;

    setState(() {
      _axis1Name = preset.attributes[0].name;
      _axis1Values
        ..clear()
        ..addAll(preset.attributes[0].values);
      _axis1ValueController.clear();

      if (preset.attributes.length > 1) {
        _hasSecondAxis = true;
        _axis2Name = preset.attributes[1].name;
        _axis2Values
          ..clear()
          ..addAll(preset.attributes[1].values);
        _axis2ValueController.clear();
      } else {
        _hasSecondAxis = false;
        _axis2Name = '';
        _axis2Values.clear();
        _axis2ValueController.clear();
      }

      _axisResetVersion++;
      _rebuildCombinations();
    });
    _emitResult();
  }

  @override
  void dispose() {
    _axis1ValueController.dispose();
    _axis2ValueController.dispose();
    _defaultCostController.dispose();
    _defaultPriceController.dispose();
    for (final row in _rowsByKey.values) {
      row.dispose();
    }
    super.dispose();
  }

  VariantAttributeDefinition? _findDefinition(String axisName) {
    final lower = axisName.trim().toLowerCase();
    if (lower.isEmpty) return null;
    for (final attr in widget.availableAttributes) {
      if (attr.name.trim().toLowerCase() == lower) {
        return attr;
      }
    }
    return null;
  }

  void _addValueToAxis(int axisIndex, String rawValue) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return;

    final targetList = axisIndex == 1 ? _axis1Values : _axis2Values;
    final alreadyExists = targetList.any(
      (existing) => existing.toLowerCase() == trimmed.toLowerCase(),
    );
    if (alreadyExists) {
      if (axisIndex == 1) {
        _axis1ValueController.clear();
      } else {
        _axis2ValueController.clear();
      }
      return;
    }

    setState(() {
      targetList.add(trimmed);
      if (axisIndex == 1) {
        _axis1ValueController.clear();
      } else {
        _axis2ValueController.clear();
      }
      _rebuildCombinations();
    });
    _emitResult();
  }

  void _removeValueFromAxis(int axisIndex, String value) {
    setState(() {
      final targetList = axisIndex == 1 ? _axis1Values : _axis2Values;
      targetList.remove(value);
      _rebuildCombinations();
    });
    _emitResult();
  }

  void _enableSecondAxis() {
    if (_hasSecondAxis) return;
    setState(() {
      _hasSecondAxis = true;
      _rebuildCombinations();
    });
    _emitResult();
  }

  void _disableSecondAxis() {
    if (!_hasSecondAxis) return;
    setState(() {
      _hasSecondAxis = false;
      _axis2Name = '';
      _axis2Values.clear();
      _axis2ValueController.clear();
      _rebuildCombinations();
    });
    _emitResult();
  }

  void _rebuildCombinations() {
    final rawAxes = <String>[
      _axis1Name.trim(),
      if (_hasSecondAxis) _axis2Name.trim(),
    ];

    String? error;
    List<String> normalizedAxes = const [];

    if (rawAxes.any((a) => a.isEmpty)) {
      error = _hasSecondAxis
          ? 'Ingresa el nombre de ambos ejes de variante.'
          : 'Ingresa el nombre del eje de variante.';
    } else {
      try {
        normalizedAxes = ProductVariantPolicy.normalizeVariantAxes(rawAxes);
      } on ArgumentError catch (e) {
        error = e.message?.toString() ?? 'Ejes de variante inválidos.';
      }
    }

    if (error == null) {
      if (_axis1Values.isEmpty) {
        error = 'Agrega al menos un valor para "${normalizedAxes.first}".';
      } else if (_hasSecondAxis && _axis2Values.isEmpty) {
        error = 'Agrega al menos un valor para "${normalizedAxes[1]}".';
      }
    }

    final totalCombinations = _hasSecondAxis
        ? _axis1Values.length * _axis2Values.length
        : _axis1Values.length;

    if (error == null &&
        totalCombinations > ProductVariantPolicy.maxVariantsPerRequest) {
      error =
          'Máximo ${ProductVariantPolicy.maxVariantsPerRequest} variantes por creación '
          '(actual: $totalCombinations). Reduce los valores de los ejes.';
    }

    if (error != null || normalizedAxes.isEmpty) {
      _validationError = error;
      _orderedRows = [];
      return;
    }

    final combinations = <Map<String, String>>[];
    if (!_hasSecondAxis) {
      final axis1 = normalizedAxes[0];
      for (final v1 in _axis1Values) {
        combinations.add({axis1: v1});
      }
    } else {
      final axis1 = normalizedAxes[0];
      final axis2 = normalizedAxes[1];
      for (final v1 in _axis1Values) {
        for (final v2 in _axis2Values) {
          combinations.add({axis1: v1, axis2: v2});
        }
      }
    }

    try {
      ProductVariantPolicy.validateNoDuplicateCombinations(combinations);
    } on ArgumentError catch (e) {
      _validationError = e.message?.toString() ?? 'Combinaciones duplicadas.';
      _orderedRows = [];
      return;
    }

    final nextOrdered = <_VariantRowDraft>[];
    final activeKeys = <String>{};

    for (final combo in combinations) {
      final key = ProductVariantPolicy.combinationKey(combo);
      activeKeys.add(key);
      final existing = _rowsByKey[key];
      if (existing != null) {
        existing.attributes = combo;
        nextOrdered.add(existing);
      } else {
        final draft = _VariantRowDraft(
          attributes: combo,
          combinationKey: key,
        );
        _rowsByKey[key] = draft;
        nextOrdered.add(draft);
      }
    }

    // Limpia borradores que ya no están activos
    final keysToRemove =
        _rowsByKey.keys.where((k) => !activeKeys.contains(k)).toList();
    for (final k in keysToRemove) {
      _rowsByKey.remove(k)?.dispose();
    }

    _validationError = null;
    _orderedRows = nextOrdered;
  }

  void _emitResult() {
    final defaultCostDouble = double.tryParse(
          _defaultCostController.text.trim().replaceAll(',', ''),
        ) ??
        0.0;
    final defaultCostCents = defaultCostDouble > 0
        ? NumberFormatter.convertFromDoubleToCents(defaultCostDouble)
        : 0;

    final defaultPriceDouble = double.tryParse(
          _defaultPriceController.text.trim().replaceAll(',', ''),
        ) ??
        0.0;
    final defaultSalePrice1 = defaultPriceDouble > 0
        ? NumberFormatter.convertFromDoubleToCents(defaultPriceDouble)
        : null;

    if (_validationError != null || _orderedRows.isEmpty) {
      widget.onChanged(
        VariantBuilderResult(
          axes: const [],
          variants: const [],
          defaultSalePrice1: defaultSalePrice1,
          validationError:
              _validationError ?? 'Define al menos un eje y una variante.',
        ),
      );
      return;
    }

    final axes = ProductVariantPolicy.normalizeVariantAxes([
      _axis1Name.trim(),
      if (_hasSecondAxis) _axis2Name.trim(),
    ]);

    final variants = _orderedRows
        .map(
          (row) => row.toVariantChildInput(
            overrideCode: _useCustomCodePerVariant ? null : '',
            overrideCostCents: _useSameCostAndPrice ? defaultCostCents : null,
            overridePriceCents:
                _useSameCostAndPrice ? (defaultSalePrice1 ?? 0) : null,
          ),
        )
        .toList();

    widget.onChanged(
      VariantBuilderResult(
        axes: axes,
        variants: variants,
        defaultSalePrice1: defaultSalePrice1,
      ),
    );
  }

  Widget _buildAxisEditor({
    required int axisIndex,
    required String axisName,
    required List<String> values,
    required TextEditingController valueController,
    required ValueChanged<String> onAxisNameChanged,
    VoidCallback? onRemoveAxis,
  }) {
    final suggestionNames = widget.availableAttributes
        .map((a) => a.name.trim())
        .where((n) => n.isNotEmpty)
        .toList();

    final matchedDefinition = _findDefinition(axisName);
    final suggestedValues = matchedDefinition?.values
            .where(
              (s) => !values.any((v) => v.toLowerCase() == s.toLowerCase()),
            )
            .toList() ??
        const <String>[];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Autocomplete<String>(
                  key: ValueKey('variant_axis_${axisIndex}_ac_$_axisResetVersion'),
                  initialValue: TextEditingValue(text: axisName),
                  optionsBuilder: (textEditingValue) {
                    final query = textEditingValue.text.trim().toLowerCase();
                    if (query.isEmpty) return suggestionNames;
                    return suggestionNames.where(
                      (opt) => opt.toLowerCase().contains(query),
                    );
                  },
                  onSelected: (selection) {
                    onAxisNameChanged(selection);
                  },
                  fieldViewBuilder: (
                    context,
                    textController,
                    focusNode,
                    onFieldSubmitted,
                  ) {
                    if (textController.text != axisName &&
                        axisName.isNotEmpty &&
                        textController.text.isEmpty) {
                      textController.text = axisName;
                    }
                    return TextField(
                      key: ValueKey('variant_axis_${axisIndex}_input'),
                      controller: textController,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        labelText: 'Eje $axisIndex (ej. Talla, Color)',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: onAxisNameChanged,
                    );
                  },
                ),
              ),
              if (onRemoveAxis != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  key: const ValueKey('variant_remove_second_axis_btn'),
                  tooltip: 'Quitar segundo eje',
                  onPressed: onRemoveAxis,
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: ValueKey('variant_axis_${axisIndex}_value_input'),
                  controller: valueController,
                  decoration: const InputDecoration(
                    labelText: 'Agregar valor (ej. S, M, Rojo)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (val) => _addValueToAxis(axisIndex, val),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                key: ValueKey('variant_axis_${axisIndex}_add_value_btn'),
                tooltip: 'Agregar valor',
                onPressed: () =>
                    _addValueToAxis(axisIndex, valueController.text),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (values.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: values
                  .map(
                    (val) => InputChip(
                      label: Text(val),
                      onDeleted: () => _removeValueFromAxis(axisIndex, val),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (suggestedValues.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Sugerencias:',
              style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: suggestedValues
                  .map(
                    (val) => ActionChip(
                      label: Text('+ $val', style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _addValueToAxis(axisIndex, val),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  double _tableWidth() {
    var width = 300.0; // Variante + Stock
    if (_useCustomCodePerVariant) width += 140.0;
    if (!_useSameCostAndPrice) width += 180.0;
    return width;
  }

  FocusNode _firstFocusForRow(_VariantRowDraft row) {
    return _useCustomCodePerVariant ? row.codeFocus : row.stockFocus;
  }

  Widget _buildCellNavigation({
    required int rowIndex,
    required FocusNode Function(_VariantRowDraft row) focusForRow,
    required Widget child,
  }) {
    return Focus(
      skipTraversal: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
          if (rowIndex + 1 < _orderedRows.length) {
            focusForRow(_orderedRows[rowIndex + 1]).requestFocus();
            return KeyEventResult.handled;
          }
        } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
          if (rowIndex - 1 >= 0) {
            focusForRow(_orderedRows[rowIndex - 1]).requestFocus();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeAxes = [
      if (_axis1Name.trim().isNotEmpty) _axis1Name.trim(),
      if (_hasSecondAxis && _axis2Name.trim().isNotEmpty) _axis2Name.trim(),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.indigo.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.style_outlined, size: 18, color: Colors.indigo.shade700),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Configuración de Variantes (${_orderedRows.length} combinaciones)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: Colors.indigo.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Presets rápidos:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.indigo.shade900,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kBuiltInVariantPresets
                .map(
                  (preset) => ActionChip(
                    key: ValueKey('variant_preset_${preset.label}'),
                    label: Text(
                      preset.label,
                      style: const TextStyle(fontSize: 12),
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _applyPreset(preset),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          _buildAxisEditor(
            axisIndex: 1,
            axisName: _axis1Name,
            values: _axis1Values,
            valueController: _axis1ValueController,
            onAxisNameChanged: (val) {
              setState(() {
                _axis1Name = val;
                _rebuildCombinations();
              });
              _emitResult();
            },
          ),
          const SizedBox(height: 8),
          if (!_hasSecondAxis)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('variant_add_second_axis_btn'),
                onPressed: _enableSecondAxis,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Agregar segundo eje'),
              ),
            )
          else
            _buildAxisEditor(
              axisIndex: 2,
              axisName: _axis2Name,
              values: _axis2Values,
              valueController: _axis2ValueController,
              onAxisNameChanged: (val) {
                setState(() {
                  _axis2Name = val;
                  _rebuildCombinations();
                });
                _emitResult();
              },
              onRemoveAxis: _disableSecondAxis,
            ),
          const SizedBox(height: 10),
          Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                CheckboxListTile(
                  key: const ValueKey('variant_custom_code_checkbox'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _useCustomCodePerVariant,
                  title: const Text(
                    'Código distinto por variante',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _useCustomCodePerVariant
                        ? 'Captura un código personalizado para cada variante.'
                        : 'Se genera un código automático para cada variante.',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                  ),
                  onChanged: (value) {
                    setState(() => _useCustomCodePerVariant = value ?? false);
                    _emitResult();
                  },
                ),
                CheckboxListTile(
                  key: const ValueKey('variant_same_cost_price_switch'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _useSameCostAndPrice,
                  title: const Text(
                    'Usar el mismo costo y precio para todas las variantes',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _useSameCostAndPrice
                        ? 'Aplica el mismo costo y precio a todas las combinaciones.'
                        : 'Edita costo y precio de venta individualmente en la tabla.',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                  ),
                  onChanged: (value) {
                    setState(() => _useSameCostAndPrice = value ?? true);
                    _emitResult();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (_useSameCostAndPrice)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('variant_default_cost_input'),
                    controller: _defaultCostController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: const [DecimalTextInputFormatter()],
                    decoration: InputDecoration(
                      labelText:
                          'Costo inicial (${NumberFormatter.currencySymbol}, todas)',
                      hintText: '0.00',
                      isDense: true,
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    onChanged: (_) => _emitResult(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey('variant_default_sale_price_input'),
                    controller: _defaultPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: const [DecimalTextInputFormatter()],
                    decoration: InputDecoration(
                      labelText:
                          'Precio de venta (${NumberFormatter.currencySymbol}, todas)',
                      hintText: '0.00',
                      isDense: true,
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    onChanged: (_) => _emitResult(),
                  ),
                ),
              ],
            )
          else
            TextField(
              key: const ValueKey('variant_default_sale_price_input'),
              controller: _defaultPriceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [DecimalTextInputFormatter()],
              decoration: InputDecoration(
                labelText:
                    'Precio de venta base común (${NumberFormatter.currencySymbol}, opcional)',
                hintText: '0.00',
                isDense: true,
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              onChanged: (_) => _emitResult(),
            ),
          if (_validationError != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Text(
                _validationError!,
                style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
              ),
            ),
          ],
          if (_orderedRows.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Detalle por variante',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                child: SizedBox(
                  width: _tableWidth(),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              flex: 3,
                              child: Text(
                                'Variante',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            if (_useCustomCodePerVariant) ...[
                              const SizedBox(width: 8),
                              const Expanded(
                                flex: 2,
                                child: Text(
                                  'Código (Opc.)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            const Expanded(
                              flex: 2,
                              child: Text(
                                'Stock ini.',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            if (!_useSameCostAndPrice) ...[
                              const SizedBox(width: 8),
                              const Expanded(
                                flex: 2,
                                child: Text(
                                  'Costo ini.',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                flex: 2,
                                child: Text(
                                  'Precio ini.',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      ...List.generate(_orderedRows.length, (index) {
                        final row = _orderedRows[index];
                        final label = ProductVariantPolicy.buildVariantName(
                          '',
                          activeAxes,
                          row.attributes,
                        );
                        final suggestedCode =
                            ProductVariantPolicy.buildVariantCode(
                          parentCode: widget.parentCode,
                          parentName: widget.parentName,
                          axes: activeAxes,
                          attributes: row.attributes,
                        );
                        final isLastRow = index == _orderedRows.length - 1;
                        return Container(
                          key: ValueKey('variant_row_$index'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              left: BorderSide(color: Colors.grey.shade300),
                              right: BorderSide(color: Colors.grey.shade300),
                              bottom: BorderSide(color: Colors.grey.shade300),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  label,
                                  style: const TextStyle(fontSize: 12.5),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_useCustomCodePerVariant) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: _buildCellNavigation(
                                    rowIndex: index,
                                    focusForRow: (r) => r.codeFocus,
                                    child: TextFormField(
                                      key: ValueKey('variant_code_$index'),
                                      controller: row.codeController,
                                      focusNode: row.codeFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          row.stockFocus.requestFocus(),
                                      decoration: InputDecoration(
                                        hintText: suggestedCode,
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        border: const OutlineInputBorder(),
                                      ),
                                      onChanged: (_) => _emitResult(),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: _buildCellNavigation(
                                  rowIndex: index,
                                  focusForRow: (r) => r.stockFocus,
                                  child: TextFormField(
                                    key: ValueKey('variant_stock_$index'),
                                    controller: row.stockController,
                                    focusNode: row.stockFocus,
                                    textInputAction: _useSameCostAndPrice &&
                                            isLastRow
                                        ? TextInputAction.done
                                        : TextInputAction.next,
                                    onFieldSubmitted: (_) {
                                      if (!_useSameCostAndPrice) {
                                        row.costFocus.requestFocus();
                                      } else if (!isLastRow) {
                                        _firstFocusForRow(
                                          _orderedRows[index + 1],
                                        ).requestFocus();
                                      } else {
                                        FocusScope.of(context).unfocus();
                                      }
                                    },
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      IntegerTextInputFormatter(),
                                    ],
                                    decoration: const InputDecoration(
                                      hintText: '0',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 8,
                                      ),
                                      border: OutlineInputBorder(),
                                    ),
                                    onChanged: (_) => _emitResult(),
                                  ),
                                ),
                              ),
                              if (!_useSameCostAndPrice) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: _buildCellNavigation(
                                    rowIndex: index,
                                    focusForRow: (r) => r.costFocus,
                                    child: TextFormField(
                                      key: ValueKey('variant_cost_$index'),
                                      controller: row.costController,
                                      focusNode: row.costFocus,
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          row.priceFocus.requestFocus(),
                                      keyboardType: const TextInputType
                                          .numberWithOptions(
                                        decimal: true,
                                      ),
                                      inputFormatters: const [
                                        DecimalTextInputFormatter(),
                                      ],
                                      decoration: const InputDecoration(
                                        hintText: '0.00',
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        border: OutlineInputBorder(),
                                      ),
                                      onChanged: (_) => _emitResult(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: _buildCellNavigation(
                                    rowIndex: index,
                                    focusForRow: (r) => r.priceFocus,
                                    child: TextFormField(
                                      key: ValueKey('variant_price_$index'),
                                      controller: row.priceController,
                                      focusNode: row.priceFocus,
                                      textInputAction: isLastRow
                                          ? TextInputAction.done
                                          : TextInputAction.next,
                                      onFieldSubmitted: (_) {
                                        if (!isLastRow) {
                                          _firstFocusForRow(
                                            _orderedRows[index + 1],
                                          ).requestFocus();
                                        } else {
                                          FocusScope.of(context).unfocus();
                                        }
                                      },
                                      keyboardType: const TextInputType
                                          .numberWithOptions(
                                        decimal: true,
                                      ),
                                      inputFormatters: const [
                                        DecimalTextInputFormatter(),
                                      ],
                                      decoration: const InputDecoration(
                                        hintText: '0.00',
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        border: OutlineInputBorder(),
                                      ),
                                      onChanged: (_) => _emitResult(),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
