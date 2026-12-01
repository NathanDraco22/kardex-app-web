part of 'create_product_dialog.dart';

class ExtraUnitsSection extends StatefulWidget {
  const ExtraUnitsSection({
    super.key,
    required this.creationMap,
    this.currentProduct,
    this.onPresetApplied,
  });

  final Map creationMap;
  final ProductInDb? currentProduct;
  final ValueChanged<BaseUnitScale>? onPresetApplied;

  @override
  State<ExtraUnitsSection> createState() => _ExtraUnitsSectionState();
}

class _ExtraUnitsSectionState extends State<ExtraUnitsSection> {
  final List<ExtraUnit> _extraUnits = [];
  int _defaultUnitIndex = 0;
  int _wholesaleUnitIndex = 0;
  int _priceUnitFactor = 1;
  bool _showBasicUnit = true;

  @override
  void initState() {
    super.initState();
    if (widget.currentProduct != null) {
      _extraUnits.addAll(widget.currentProduct!.extraUnits);
      _defaultUnitIndex = widget.currentProduct!.defaultUnitIndex;
      _wholesaleUnitIndex = widget.currentProduct!.wholesaleUnitIndex;
      _priceUnitFactor = widget.currentProduct!.priceUnitFactor;
      _showBasicUnit = widget.currentProduct!.showBasicUnit;
    } else {
      final rawFactor = (widget.creationMap['priceUnitFactor'] as num?)?.toInt() ?? 1;
      _priceUnitFactor = rawFactor < 1 ? 1 : rawFactor;
      _showBasicUnit = widget.creationMap['showBasicUnit'] as bool? ?? true;
    }
    _syncToMap();
  }

  void _syncToMap() {
    widget.creationMap['extraUnits'] = _extraUnits.map((e) => e.toJson()).toList();
    if (_defaultUnitIndex > _extraUnits.length) {
      _defaultUnitIndex = 0;
    }
    widget.creationMap['defaultUnitIndex'] = _defaultUnitIndex;

    if (_wholesaleUnitIndex > _extraUnits.length) {
      _wholesaleUnitIndex = 0;
    }
    widget.creationMap['wholesaleUnitIndex'] = _wholesaleUnitIndex;
    widget.creationMap['priceUnitFactor'] = _priceUnitFactor < 1 ? 1 : _priceUnitFactor;
    widget.creationMap['showBasicUnit'] = _extraUnits.isEmpty ? true : _showBasicUnit;
  }

  void _warnIfPriceConditionsExist(int previousDefaultIndex) {
    if (_defaultUnitIndex == previousDefaultIndex) return;
    final rawConditions = widget.creationMap['priceConditions'];
    if (rawConditions is! List || rawConditions.isEmpty) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Cambió la unidad por defecto; revisa las Condiciones de Precios del producto.',
        ),
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<bool> _confirmBaseUnitChange(String currentBaseUnit, String newBaseUnit) {
    return DialogManager.confirmActionDialog(
      context,
      'Se cambiará la unidad base del producto de "$currentBaseUnit" a "$newBaseUnit". '
      'El stock existente no se convierte automáticamente.',
    );
  }

  Future<void> _applyPreset() async {
    final preset = await showUnitScalePresetSelectorDialog(context);
    if (preset == null) return;
    if (!mounted) return;

    final currentBaseUnit = widget.creationMap['unitName'] as String? ?? widget.currentProduct?.unitName ?? '';
    if (currentBaseUnit.isNotEmpty && currentBaseUnit != preset.baseUnit) {
      final confirmed = await _confirmBaseUnitChange(currentBaseUnit, preset.baseUnit);
      if (!confirmed) return;
    }

    if (!mounted) return;

    final previousDefaultIndex = _defaultUnitIndex;
    setState(() {
      _extraUnits.clear();
      _extraUnits.addAll(preset.units);
      _defaultUnitIndex = preset.defaultUnitIndex;
      _wholesaleUnitIndex = preset.wholesaleUnitIndex;
      _priceUnitFactor = preset.priceUnitFactor;
      _showBasicUnit = preset.showBasicUnit;
      _syncToMap();
    });

    widget.creationMap['unitName'] = preset.baseUnit;
    widget.onPresetApplied?.call(preset);

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Medidas "${preset.name}" aplicadas correctamente'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _warnIfPriceConditionsExist(previousDefaultIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String baseUnitName = widget.creationMap['unitName'] as String? ?? widget.currentProduct?.unitName ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (FeatureFlags.showUnitScales)
              FilledButton.tonalIcon(
                onPressed: _applyPreset,
                icon: const Icon(Icons.straighten, size: 18, color: Colors.white),
                label: const Text("Usar Medidas", style: TextStyle(color: Colors.white)),
              ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
              ),
              onPressed: () async {
                final result = await showProductExtraUnitsEditor(
                  context,
                  initialExtraUnits: _extraUnits,
                  initialDefaultUnitIndex: _defaultUnitIndex,
                  initialWholesaleUnitIndex: _wholesaleUnitIndex,
                  initialPriceUnitFactor: _priceUnitFactor,
                  baseUnitName: baseUnitName,
                  initialShowBasicUnit: _showBasicUnit,
                );

                if (result != null) {
                  if (!mounted) return;

                  final resultBaseUnit = result.baseUnitName.trim();
                  final effectiveBaseUnit = resultBaseUnit.isEmpty ? baseUnitName : resultBaseUnit;
                  final previousDefaultIndex = _defaultUnitIndex;

                  setState(() {
                    _extraUnits.clear();
                    _extraUnits.addAll(result.extraUnits);
                    _defaultUnitIndex = result.defaultUnitIndex;
                    _wholesaleUnitIndex = result.wholesaleUnitIndex;
                    _priceUnitFactor = result.priceUnitFactor;
                    _showBasicUnit = result.showBasicUnit;
                    if (effectiveBaseUnit.isNotEmpty) {
                      widget.creationMap['unitName'] = effectiveBaseUnit;
                    }
                    _syncToMap();
                  });
                  _warnIfPriceConditionsExist(previousDefaultIndex);

                  if (effectiveBaseUnit.isNotEmpty) {
                    widget.onPresetApplied?.call(
                      BaseUnitScale(
                        name: 'Medidas aplicadas',
                        baseUnit: effectiveBaseUnit,
                        units: result.extraUnits,
                        defaultUnitIndex: result.defaultUnitIndex,
                        wholesaleUnitIndex: result.wholesaleUnitIndex,
                        priceUnitFactor: result.priceUnitFactor,
                        showBasicUnit: result.showBasicUnit,
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.scale),
              label: Text("Unidades Extra (${_extraUnits.length})"),
            ),
          ],
        ),
      ],
    );
  }
}
