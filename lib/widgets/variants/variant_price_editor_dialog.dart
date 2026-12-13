import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Abre la pantalla de edición de precios para un producto padre con variantes.
///
/// Retorna la lista de variantes actualizadas o `null` si el usuario cancela.
Future<List<ProductInDbInBranch>?> showVariantPriceEditor(
  BuildContext context,
  ProductInDbInBranch parentProduct, {
  ProductsRepository? productsRepository,
  String? branchId,
}) {
  final repository = productsRepository ?? context.read<ProductsRepository>();
  final resolvedBranchId = _resolveActiveBranchId(
    explicitBranchId: branchId,
    parentProduct: parentProduct,
  );

  return Navigator.push<List<ProductInDbInBranch>>(
    context,
    MaterialPageRoute(
      builder: (_) => VariantPriceEditorScreen(
        parentProduct: parentProduct,
        productsRepository: repository,
        branchId: resolvedBranchId,
      ),
    ),
  );
}

String? _resolveActiveBranchId({
  String? explicitBranchId,
  required ProductInDbInBranch parentProduct,
}) {
  final trimmedExplicit = explicitBranchId?.trim();
  if (trimmedExplicit != null && trimmedExplicit.isNotEmpty) {
    return trimmedExplicit;
  }
  if (getIt.isRegistered<AuthCubit>()) {
    final authState = getIt<AuthCubit>().state;
    if (authState is Authenticated && authState.branch.id.isNotEmpty) {
      return authState.branch.id;
    }
  }
  final parentBranch = parentProduct.account.branchId.trim();
  if (parentBranch.isNotEmpty) {
    return parentBranch;
  }
  return null;
}

/// Alias de compatibilidad para [VariantPriceEditorScreen].
typedef VariantPriceEditorDialog = VariantPriceEditorScreen;

/// Pantalla completa para actualizar precios por niveles de todas las variantes
/// o de un subconjunto seleccionado por eje/atributo o manualmente.
class VariantPriceEditorScreen extends StatefulWidget {
  const VariantPriceEditorScreen({
    super.key,
    required this.parentProduct,
    required this.productsRepository,
    this.branchId,
    this.policy,
  });

  final ProductInDbInBranch parentProduct;
  final ProductsRepository productsRepository;
  final String? branchId;
  final AppSettingsPolicy? policy;

  @override
  State<VariantPriceEditorScreen> createState() =>
      _VariantPriceEditorScreenState();
}

class _VariantPriceEditorScreenState extends State<VariantPriceEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _priceControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );

  late final AppSettingsPolicy _policy;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  String? _submitError;
  List<ProductInDbInBranch> _variants = const [];
  bool _applyToAll = true;
  final Set<String> _selectedVariantIds = <String>{};
  final Set<int> _dirtyLevels = <int>{};

  @override
  void initState() {
    super.initState();
    _policy = widget.policy ??
        (getIt.isRegistered<AppSettingsCubit>()
            ? getIt<AppSettingsCubit>().policy
            : const AppSettingsPolicy());
    _loadVariants();
  }

  @override
  void dispose() {
    for (final controller in _priceControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  String get _effectiveBranchId {
    final explicit = widget.branchId?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final parentBranch = widget.parentProduct.account.branchId.trim();
    if (parentBranch.isNotEmpty) return parentBranch;
    if (_variants.isNotEmpty) {
      final firstBranch = _variants.first.account.branchId.trim();
      if (firstBranch.isNotEmpty) return firstBranch;
    }
    return '';
  }

  Future<void> _loadVariants() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
      _submitError = null;
    });

    try {
      final variants = await widget.productsRepository.getProductVariants(
        widget.parentProduct.id,
        branchId: widget.branchId,
      );
      if (!mounted) return;
      final validIds = variants.map((v) => v.id).toSet();
      setState(() {
        _variants = variants;
        _selectedVariantIds.removeWhere((id) => !validIds.contains(id));
        _dirtyLevels.clear();
        _isLoading = false;
      });
      _syncControllersFromSelection();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = e.toString();
      });
    }
  }

  List<ProductInDbInBranch> get _targetVariants {
    if (_applyToAll) return _variants;
    return _variants
        .where((v) => _selectedVariantIds.contains(v.id))
        .toList(growable: false);
  }

  List<String> _effectiveAxes() {
    if (widget.parentProduct.variantAxes.isNotEmpty) {
      return widget.parentProduct.variantAxes;
    }
    final axes = <String>[];
    final seen = <String>{};
    for (final variant in _variants) {
      for (final key in variant.variantAttributes.keys) {
        final trimmed = key.trim();
        if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
          axes.add(trimmed);
        }
      }
    }
    return axes;
  }

  String? _attributeValue(ProductInDbInBranch variant, String axis) {
    final axisLower = axis.trim().toLowerCase();
    for (final entry in variant.variantAttributes.entries) {
      if (entry.key.trim().toLowerCase() == axisLower) {
        return entry.value.trim();
      }
    }
    return null;
  }

  List<String> _valuesForAxis(String axis) {
    final values = <String>[];
    final seen = <String>{};
    for (final variant in _variants) {
      final val = _attributeValue(variant, axis);
      if (val != null && val.isNotEmpty && seen.add(val.toLowerCase())) {
        values.add(val);
      }
    }
    return values;
  }

  List<String> _matchingVariantIds(String axis, String value) {
    final targetLower = value.trim().toLowerCase();
    final ids = <String>[];
    for (final variant in _variants) {
      final val = _attributeValue(variant, axis);
      if (val != null && val.toLowerCase() == targetLower) {
        ids.add(variant.id);
      }
    }
    return ids;
  }

  bool _isAxisValueSelected(String axis, String value) {
    final ids = _matchingVariantIds(axis, value);
    return ids.isNotEmpty && ids.every(_selectedVariantIds.contains);
  }

  void _toggleAxisValue(String axis, String value) {
    final ids = _matchingVariantIds(axis, value);
    if (ids.isEmpty) return;
    setState(() {
      _submitError = null;
      if (ids.every(_selectedVariantIds.contains)) {
        _selectedVariantIds.removeAll(ids);
      } else {
        _selectedVariantIds.addAll(ids);
      }
    });
    _syncControllersFromSelection();
  }

  void _toggleVariant(String variantId, bool selected) {
    setState(() {
      _submitError = null;
      if (selected) {
        _selectedVariantIds.add(variantId);
      } else {
        _selectedVariantIds.remove(variantId);
      }
    });
    _syncControllersFromSelection();
  }

  int _priceForLevel(ProductInDbInBranch variant, int level) {
    final profile = variant.saleProfile;
    return switch (level) {
      1 => profile.salePrice,
      2 => profile.salePrice2,
      3 => profile.salePrice3,
      4 => profile.salePrice4,
      5 => profile.salePrice5,
      6 => profile.salePrice6,
      _ => 0,
    };
  }

  void _syncControllersFromSelection() {
    final maxLevel = _policy.maxPriceLevel.clamp(1, 6);
    final targets = _targetVariants;
    for (var level = 1; level <= maxLevel; level++) {
      if (_dirtyLevels.contains(level)) continue;
      final controller = _priceControllers[level - 1];
      if (targets.isEmpty) {
        controller.text = '';
        continue;
      }
      final first = _priceForLevel(targets.first, level);
      final allSame = targets.every((v) => _priceForLevel(v, level) == first);
      if (allSame && first > 0) {
        controller.text =
            NumberFormatter.convertFromCentsToDouble(first).toStringAsFixed(2);
      } else {
        controller.text = '';
      }
    }
  }

  String _hintForLevel(int level) {
    final targets = _targetVariants;
    if (targets.isEmpty) return 'Sin cambio';
    final values = targets
        .map((v) => _priceForLevel(v, level))
        .toList(growable: false);
    final first = values.first;
    final allSame = values.every((v) => v == first);
    if (!allSame) {
      return 'Varía: ${_formatCentsRange(values)}';
    }
    if (first == 0) {
      return 'Sin definir';
    }
    return 'Sin cambio';
  }

  int? _parsePositiveCents(int index, int maxLevel) {
    if (index >= maxLevel) return null;
    final text = _priceControllers[index].text.trim().replaceAll(',', '');
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed <= 0) return null;
    final cents = NumberFormatter.convertFromDoubleToCents(parsed);
    return cents > 0 ? cents : null;
  }

  String _formatCentsRange(List<int> values) {
    if (values.isEmpty) return '—';
    var minVal = values.first;
    var maxVal = values.first;
    for (final value in values.skip(1)) {
      if (value < minVal) minVal = value;
      if (value > maxVal) maxVal = value;
    }
    final minStr = NumberFormatter.convertToMoneyLike(minVal);
    if (minVal == maxVal) return minStr;
    final maxStr = NumberFormatter.convertToMoneyLike(maxVal);
    return '$minStr – $maxStr';
  }

  String _formatVariantLabel(ProductInDbInBranch variant) {
    if (variant.variantAttributes.isEmpty) return variant.name;
    final axes = _effectiveAxes();
    if (axes.isEmpty) {
      return variant.variantAttributes.entries
          .map((e) => '${e.key}: ${e.value}')
          .join(' • ');
    }
    final parts = <String>[];
    for (final axis in axes) {
      final val = _attributeValue(variant, axis);
      if (val != null && val.isNotEmpty) {
        parts.add('$axis: $val');
      }
    }
    return parts.isEmpty ? variant.name : parts.join(' • ');
  }

  Future<void> _save() async {
    setState(() => _submitError = null);

    if (_variants.isEmpty) return;

    if (!_applyToAll && _selectedVariantIds.isEmpty) {
      setState(() {
        _submitError = 'Selecciona al menos una variante.';
      });
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final maxLevel = _policy.maxPriceLevel.clamp(1, 6);
    final p1 = _parsePositiveCents(0, maxLevel);
    final p2 = _parsePositiveCents(1, maxLevel);
    final p3 = _parsePositiveCents(2, maxLevel);
    final p4 = _parsePositiveCents(3, maxLevel);
    final p5 = _parsePositiveCents(4, maxLevel);
    final p6 = _parsePositiveCents(5, maxLevel);

    if (p1 == null &&
        p2 == null &&
        p3 == null &&
        p4 == null &&
        p5 == null &&
        p6 == null) {
      setState(() {
        _submitError = 'Ingresa al menos un precio válido mayor a 0.';
      });
      return;
    }

    setState(() => _isSaving = true);

    try {
      final request = BulkUpdateVariantPricesRequest(
        branchId: _effectiveBranchId,
        salePrice1: p1,
        salePrice2: p2,
        salePrice3: p3,
        salePrice4: p4,
        salePrice5: p5,
        salePrice6: p6,
        onlyVariantIds: _applyToAll ? null : _selectedVariantIds.toList(),
      );

      final updated = await widget.productsRepository.bulkUpdateVariantPrices(
        widget.parentProduct.id,
        request,
      );

      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxLevel = _policy.maxPriceLevel.clamp(1, 6);
    final axes = _effectiveAxes();
    final hasCode = widget.parentProduct.displayCode.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Precios de variantes: ${widget.parentProduct.name}',
              overflow: TextOverflow.ellipsis,
            ),
            if (hasCode || axes.isNotEmpty)
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (hasCode)
                    Text(
                      'Código: ${widget.parentProduct.displayCode}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  if (axes.isNotEmpty)
                    Text(
                      'Ejes: ${axes.join(', ')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                ],
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _isSaving ? null : _loadVariants,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar variantes',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildBody(context, maxLevel),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: (_isLoading ||
                            _loadError != null ||
                            _variants.isEmpty ||
                            _isSaving)
                        ? null
                        : _save,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: Text(_isSaving ? 'Guardando...' : 'Guardar precios'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, int maxLevel) {
    if (_isLoading) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Cargando variantes...'),
            ],
          ),
        ),
      );
    }

    if (_loadError != null) {
      return SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, color: Colors.red.shade700, size: 36),
              const SizedBox(height: 8),
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red.shade700),
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: _loadVariants,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_variants.isEmpty) {
      return SizedBox(
        height: 160,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_outlined,
                  color: Colors.grey.shade500, size: 36),
              const SizedBox(height: 8),
              Text(
                'Este producto no tiene variantes registradas en esta sucursal.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      );
    }

    final targets = _targetVariants;
    final totalCount = _variants.length;
    final targetCount = targets.length;
    final currentPriceText = _formatCentsRange(
      targets.map((v) => v.saleProfile.salePrice).toList(growable: false),
    );
    final avgCostText = _formatCentsRange(
      targets.map((v) => v.account.averageCost).toList(growable: false),
    );

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment<bool>(
                          value: true,
                          label: Text('Todas las variantes ($totalCount)'),
                        ),
                        const ButtonSegment<bool>(
                          value: false,
                          label: Text('Por eje / selección'),
                        ),
                      ],
                      selected: {_applyToAll},
                      showSelectedIcon: false,
                      onSelectionChanged: _isSaving
                          ? null
                          : (selection) {
                              if (selection.isNotEmpty) {
                                setState(() {
                                  _applyToAll = selection.first;
                                  _submitError = null;
                                });
                                _syncControllersFromSelection();
                              }
                            },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Aplicando a $targetCount de $totalCount variantes',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: targetCount == 0
                            ? Colors.red.shade700
                            : Colors.grey.shade700,
                      ),
                    ),
                    if (!_applyToAll) ...[
                      const SizedBox(height: 12),
                      _buildAxisChips(context),
                      const SizedBox(height: 8),
                      _buildVariantSelectionList(context),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildReferenceSummaryCard(
                      context,
                      currentPriceText: currentPriceText,
                      avgCostText: avgCostText,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Deja en blanco los niveles que no deseas modificar.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildPriceFieldsGrid(maxLevel),
                    if (_submitError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _submitError!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAxisChips(BuildContext context) {
    final axes = _effectiveAxes();
    if (axes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final axis in axes) ...[
          Builder(
            builder: (context) {
              final values = _valuesForAxis(axis);
              if (values.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$axis:',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final val in values)
                      FilterChip(
                        label: Text('$axis: $val'),
                        selected: _isAxisValueSelected(axis, val),
                        visualDensity: VisualDensity.compact,
                        onSelected: _isSaving
                            ? null
                            : (_) => _toggleAxisValue(axis, val),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildVariantSelectionList(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 260),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: _variants.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          color: Colors.grey.shade200,
        ),
        itemBuilder: (context, index) {
          final variant = _variants[index];
          final isSelected = _selectedVariantIds.contains(variant.id);
          final p1Text = NumberFormatter.convertToMoneyLike(
            variant.saleProfile.salePrice,
          );
          return CheckboxListTile(
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            value: isSelected,
            enabled: !_isSaving,
            onChanged: (checked) => _toggleVariant(variant.id, checked == true),
            title: Text(
              _formatVariantLabel(variant),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              'Stock: ${variant.account.currentStock} • P1: $p1Text',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReferenceSummaryCard(
    BuildContext context, {
    required String currentPriceText,
    required String avgCostText,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Precio 1 actual',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 2),
                Text(
                  currentPriceText,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Costo promedio ref.',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 2),
                Text(
                  avgCostText,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.green.shade900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceFieldsGrid(int maxLevel) {
    final rowCount = (maxLevel + 1) ~/ 2;
    return Column(
      children: [
        for (var row = 0; row < rowCount; row++) ...[
          if (row > 0) const SizedBox(height: 10),
          Row(
            children: [
              for (var col = 0; col < 2; col++) ...[
                if (col > 0) const SizedBox(width: 10),
                Expanded(
                  child: (row * 2 + col) < maxLevel
                      ? _buildPriceField(row * 2 + col)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildPriceField(int index) {
    final level = index + 1;
    return TextFormField(
      controller: _priceControllers[index],
      enabled: !_isSaving,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: const [DecimalTextInputFormatter()],
      onChanged: (_) => _dirtyLevels.add(level),
      decoration: InputDecoration(
        labelText: 'Precio $level',
        hintText: _hintForLevel(level),
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: (value) {
        final text = (value ?? '').trim().replaceAll(',', '');
        if (text.isEmpty) return null;
        final parsed = double.tryParse(text);
        if (parsed == null || parsed <= 0) {
          return 'Monto inválido';
        }
        return null;
      },
    );
  }
}
