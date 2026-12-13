import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

Future<bool?> showManageProductVariantsDialog(
  BuildContext context, {
  required ProductInDb parent,
  ProductsRepository? productsRepository,
  String? branchId,
}) {
  final repository = productsRepository ?? context.read<ProductsRepository>();
  final resolvedBranchId = _resolveActiveBranchId(
    explicitBranchId: branchId,
    parent: parent,
  );

  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ManageProductVariantsDialog(
      parent: parent,
      productsRepository: repository,
      branchId: resolvedBranchId,
    ),
  );
}

String? _resolveActiveBranchId({
  String? explicitBranchId,
  required ProductInDb parent,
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
  final parentBranch = parent.branchId?.trim();
  if (parentBranch != null && parentBranch.isNotEmpty) {
    return parentBranch;
  }
  return null;
}

class ManageProductVariantsDialog extends StatefulWidget {
  const ManageProductVariantsDialog({
    super.key,
    required this.parent,
    required this.productsRepository,
    this.branchId,
  });

  final ProductInDb parent;
  final ProductsRepository productsRepository;
  final String? branchId;

  @override
  State<ManageProductVariantsDialog> createState() =>
      _ManageProductVariantsDialogState();
}

class _ManageProductVariantsDialogState
    extends State<ManageProductVariantsDialog> {
  bool _isLoading = true;
  bool _isMutating = false;
  bool _hasChanges = false;
  String? _errorMessage;
  List<ProductInDbInBranch> _variants = const [];
  final Set<String> _selectedVariantIds = <String>{};

  @override
  void initState() {
    super.initState();
    _loadVariants();
  }

  Future<void> _loadVariants() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final variants = await widget.productsRepository.getProductVariants(
        widget.parent.id,
        branchId: widget.branchId,
      );
      if (!mounted) return;
      final validIds = variants.map((v) => v.id).toSet();
      setState(() {
        _variants = variants;
        _selectedVariantIds.removeWhere((id) => !validIds.contains(id));
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _toggleSelectAll(bool? value) {
    setState(() {
      if (value == true) {
        _selectedVariantIds
          ..clear()
          ..addAll(_variants.map((v) => v.id));
      } else {
        _selectedVariantIds.clear();
      }
    });
  }

  void _toggleVariantSelection(String variantId, bool? selected) {
    setState(() {
      if (selected == true) {
        _selectedVariantIds.add(variantId);
      } else {
        _selectedVariantIds.remove(variantId);
      }
    });
  }

  Future<void> _openAddVariantsDialog() async {
    if (widget.parent.variantAxes.isEmpty) {
      _showFeedback(
        'El producto padre no tiene ejes de variante configurados.',
        isError: true,
      );
      return;
    }

    final existingKeys = _variants
        .map((v) => ProductVariantPolicy.combinationKey(v.variantAttributes))
        .toSet();

    final request = await showDialog<AddVariantsToParentRequest>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddVariantsSubDialog(
        parent: widget.parent,
        branchId: widget.branchId,
        existingVariants: _variants,
        existingCombinationKeys: existingKeys,
      ),
    );

    if (request == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.productsRepository.addVariantsToParent(
        widget.parent.id,
        request,
      );
      if (!mounted) return;
      _hasChanges = true;
      _showFeedback('Variantes agregadas correctamente.');
      await _loadVariants();
    } catch (e) {
      if (!mounted) return;
      _showFeedback('No se pudieron agregar las variantes: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _openBulkPriceDialog() async {
    final branchId = widget.branchId?.trim() ?? '';
    if (branchId.isEmpty) {
      _showFeedback(
        'Selecciona una sucursal activa para actualizar precios en lote.',
        isError: true,
      );
      return;
    }

    final request = await showDialog<BulkUpdateVariantPricesRequest>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BulkUpdatePricesSubDialog(
        branchId: branchId,
        totalVariantsCount: _variants.length,
        selectedVariantIds: _selectedVariantIds.toList(growable: false),
      ),
    );

    if (request == null || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await widget.productsRepository.bulkUpdateVariantPrices(
        widget.parent.id,
        request,
      );
      if (!mounted) return;
      _hasChanges = true;
      _showFeedback('Precios actualizados en lote.');
      await _loadVariants();
    } catch (e) {
      if (!mounted) return;
      _showFeedback(
        'No se pudieron actualizar los precios: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  void _showFeedback(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final axes = widget.parent.variantAxes;
    final allSelected =
        _variants.isNotEmpty && _selectedVariantIds.length == _variants.length;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.style_outlined, color: Colors.indigo),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Variantes de ${widget.parent.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (axes.isNotEmpty)
                              Text(
                                'Ejes: ${axes.join(' / ')}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            if (!_isLoading && _errorMessage == null)
                              Text(
                                '• ${_variants.length} variantes',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: _isMutating
                        ? null
                        : () => Navigator.of(context).pop(_hasChanges),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _isMutating ? null : _openAddVariantsDialog,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Agregar variantes'),
                      ),
                      OutlinedButton.icon(
                        onPressed:
                            (_isMutating || _isLoading || _variants.isEmpty)
                                ? null
                                : _openBulkPriceDialog,
                        icon: const Icon(Icons.price_change_outlined, size: 18),
                        label: Text(
                          _selectedVariantIds.isEmpty
                              ? 'Actualizar precios en lote'
                              : 'Actualizar precios en lote (${_selectedVariantIds.length})',
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    tooltip: 'Recargar variantes',
                    onPressed: (_isLoading || _isMutating) ? null : _loadVariants,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            if (_isMutating) const LinearProgressIndicator(minHeight: 2),
            const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
            Expanded(
              child: _buildBody(axes, allSelected),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                border: const Border(
                  top: BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isMutating
                        ? null
                        : () => Navigator.of(context).pop(_hasChanges),
                    child: const Text('Cerrar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(List<String> axes, bool allSelected) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 40, color: Colors.red.shade400),
              const SizedBox(height: 10),
              Text(
                'Error al cargar variantes:\n$_errorMessage',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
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
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Este producto padre aún no tiene variantes registradas.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ),
      );
    }

    final headerStyle = TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 12,
      color: Colors.grey.shade700,
    );

    return Column(
      children: [
        Container(
          color: Colors.grey.shade50,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Checkbox(
                value: allSelected,
                onChanged: _isMutating ? null : _toggleSelectAll,
              ),
              Expanded(
                flex: 3,
                child: Text('Atributos', style: headerStyle),
              ),
              Expanded(
                flex: 2,
                child: Text('Código', style: headerStyle),
              ),
              Expanded(
                child: Text(
                  'Stock',
                  textAlign: TextAlign.right,
                  style: headerStyle,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Precio 1',
                  textAlign: TextAlign.right,
                  style: headerStyle,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
        Expanded(
          child: ListView.separated(
            itemCount: _variants.length,
            separatorBuilder: (_, _) => const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFE2E8F0),
            ),
            itemBuilder: (context, index) {
              final variant = _variants[index];
              final isSelected = _selectedVariantIds.contains(variant.id);
              final attrText = _formatAttributes(variant, axes);

              return InkWell(
                onTap: _isMutating
                    ? null
                    : () => _toggleVariantSelection(variant.id, !isSelected),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: isSelected,
                        onChanged: _isMutating
                            ? null
                            : (val) => _toggleVariantSelection(variant.id, val),
                      ),
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              attrText,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            if (!variant.isActive)
                              Text(
                                'Inactiva',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.red.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          variant.displayCode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${variant.account.currentStock}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          NumberFormatter.convertToMoneyLike(
                            variant.saleProfile.salePrice,
                          ),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatAttributes(ProductInDbInBranch variant, List<String> axes) {
    final attrs = variant.variantAttributes;
    if (attrs.isEmpty) return variant.name;

    final parts = <String>[];
    for (final axis in axes) {
      final val = attrs[axis];
      if (val != null && val.isNotEmpty) {
        parts.add('$axis: $val');
      }
    }
    if (parts.isEmpty) {
      for (final entry in attrs.entries) {
        parts.add('${entry.key}: ${entry.value}');
      }
    }
    return parts.join(' • ');
  }
}

class _VariantDraftRow {
  _VariantDraftRow(List<String> axes)
      : axisControllers = {for (final axis in axes) axis: TextEditingController()},
        codeController = TextEditingController(),
        stockController = TextEditingController(text: '0'),
        priceController = TextEditingController();

  final Map<String, TextEditingController> axisControllers;
  final TextEditingController codeController;
  final TextEditingController stockController;
  final TextEditingController priceController;

  void dispose() {
    for (final controller in axisControllers.values) {
      controller.dispose();
    }
    codeController.dispose();
    stockController.dispose();
    priceController.dispose();
  }
}

class _AddVariantsSubDialog extends StatefulWidget {
  const _AddVariantsSubDialog({
    required this.parent,
    required this.branchId,
    required this.existingVariants,
    required this.existingCombinationKeys,
  });

  final ProductInDb parent;
  final String? branchId;
  final List<ProductInDbInBranch> existingVariants;
  final Set<String> existingCombinationKeys;

  @override
  State<_AddVariantsSubDialog> createState() => _AddVariantsSubDialogState();
}

class _AddVariantsSubDialogState extends State<_AddVariantsSubDialog> {
  final _formKey = GlobalKey<FormState>();
  final List<_VariantDraftRow> _rows = [];
  String? _copyPricesFromSiblingId;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _rows.add(_VariantDraftRow(widget.parent.variantAxes));
    if (widget.existingVariants.isNotEmpty) {
      _copyPricesFromSiblingId = widget.existingVariants.first.id;
    }
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _addRow() {
    setState(() {
      _rows.add(_VariantDraftRow(widget.parent.variantAxes));
      _validationError = null;
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
      _validationError = null;
    });
  }

  void _submit() {
    setState(() => _validationError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    try {
      if (_rows.length > ProductVariantPolicy.maxVariantsPerRequest) {
        throw ArgumentError(
          'Solo puedes agregar hasta '
          '${ProductVariantPolicy.maxVariantsPerRequest} variantes por envío.',
        );
      }
      if (widget.existingVariants.length + _rows.length >
          ProductVariantPolicy.maxChildrenPerParent) {
        throw ArgumentError(
          'Un producto padre no puede superar '
          '${ProductVariantPolicy.maxChildrenPerParent} variantes en total.',
        );
      }

      final combinations = <Map<String, String>>[];
      final inputs = <VariantChildInput>[];

      for (final row in _rows) {
        final rawAttrs = <String, String>{
          for (final axis in widget.parent.variantAxes)
            axis: row.axisControllers[axis]!.text.trim(),
        };
        final normalizedAttrs = ProductVariantPolicy.validateVariantChild(
          widget.parent.variantAxes,
          rawAttrs,
        );
        final key = ProductVariantPolicy.combinationKey(normalizedAttrs);
        if (widget.existingCombinationKeys.contains(key)) {
          throw ArgumentError(
            'La combinación ${normalizedAttrs.values.join(' / ')} ya existe.',
          );
        }

        combinations.add(normalizedAttrs);
        final initialStock = int.tryParse(row.stockController.text.trim()) ?? 0;
        final rawPrice = row.priceController.text.trim().replaceAll(',', '');
        final priceDouble =
            rawPrice.isEmpty ? 0.0 : double.tryParse(rawPrice);
        if (priceDouble == null || priceDouble < 0) {
          throw ArgumentError('Precio 1 inválido.');
        }
        final initialPriceCents = priceDouble > 0
            ? NumberFormatter.convertFromDoubleToCents(priceDouble)
            : 0;

        inputs.add(
          VariantChildInput(
            code: row.codeController.text.trim(),
            variantAttributes: normalizedAttrs,
            initialQuantity: initialStock < 0 ? 0 : initialStock,
            initialPrice: initialPriceCents,
          ),
        );
      }

      ProductVariantPolicy.validateNoDuplicateCombinations(combinations);

      Navigator.of(context).pop(
        AddVariantsToParentRequest(
          variants: inputs,
          branchId: widget.branchId,
          copyPricesFromSiblingId: _copyPricesFromSiblingId,
        ),
      );
    } on ArgumentError catch (e) {
      setState(() => _validationError = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final axes = widget.parent.variantAxes;

    return AlertDialog(
      title: const Text('Agregar variantes'),
      content: SizedBox(
        width: 640,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.existingVariants.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    initialValue: _copyPricesFromSiblingId,
                    decoration: const InputDecoration(
                      labelText: 'Copiar precios desde variante existente',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('No copiar precios'),
                      ),
                      ...widget.existingVariants.map(
                        (v) => DropdownMenuItem<String?>(
                          value: v.id,
                          child: Text(
                            v.variantAttributes.isNotEmpty
                                ? v.variantAttributes.values.join(' / ')
                                : v.name,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _copyPricesFromSiblingId = value);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                for (var i = 0; i < _rows.length; i++) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              'Combinación ${i + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const Spacer(),
                            if (_rows.length > 1)
                              IconButton(
                                tooltip: 'Quitar fila',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _removeRow(i),
                                icon: const Icon(Icons.delete_outline, size: 18),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (var j = 0; j < axes.length; j++) ...[
                              if (j > 0) const SizedBox(width: 8),
                              Expanded(
                                child: TextFormField(
                                  controller: _rows[i].axisControllers[axes[j]],
                                  decoration: InputDecoration(
                                    labelText: axes[j],
                                    border: const OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Requerido';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _rows[i].codeController,
                                decoration: const InputDecoration(
                                  labelText: 'Código (opcional)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: _rows[i].stockController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Stock inicial',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: _rows[i].priceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: const [
                                  DecimalTextInputFormatter(),
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Precio 1',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                validator: (value) {
                                  final text =
                                      (value ?? '').trim().replaceAll(',', '');
                                  if (text.isEmpty) return null;
                                  final parsed = double.tryParse(text);
                                  if (parsed == null || parsed < 0) {
                                    return 'Monto inválido';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _addRow,
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar otra combinación'),
                  ),
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _validationError!,
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                  ),
                ],
              ],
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
          onPressed: _submit,
          child: const Text('Guardar variantes'),
        ),
      ],
    );
  }
}

class _BulkUpdatePricesSubDialog extends StatefulWidget {
  const _BulkUpdatePricesSubDialog({
    required this.branchId,
    required this.totalVariantsCount,
    required this.selectedVariantIds,
  });

  final String branchId;
  final int totalVariantsCount;
  final List<String> selectedVariantIds;

  @override
  State<_BulkUpdatePricesSubDialog> createState() =>
      _BulkUpdatePricesSubDialogState();
}

class _BulkUpdatePricesSubDialogState
    extends State<_BulkUpdatePricesSubDialog> {
  final _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _priceControllers =
      List.generate(6, (_) => TextEditingController());
  late bool _onlySelected;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _onlySelected = widget.selectedVariantIds.isNotEmpty;
  }

  @override
  void dispose() {
    for (final c in _priceControllers) {
      c.dispose();
    }
    super.dispose();
  }

  int? _parseCents(TextEditingController controller) {
    final text = controller.text.trim().replaceAll(',', '');
    if (text.isEmpty) return null;
    final parsed = double.tryParse(text);
    if (parsed == null || parsed < 0) return null;
    return NumberFormatter.convertFromDoubleToCents(parsed);
  }

  void _submit() {
    setState(() => _validationError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final p1 = _parseCents(_priceControllers[0]);
    final p2 = _parseCents(_priceControllers[1]);
    final p3 = _parseCents(_priceControllers[2]);
    final p4 = _parseCents(_priceControllers[3]);
    final p5 = _parseCents(_priceControllers[4]);
    final p6 = _parseCents(_priceControllers[5]);

    if (p1 == null &&
        p2 == null &&
        p3 == null &&
        p4 == null &&
        p5 == null &&
        p6 == null) {
      setState(() {
        _validationError = 'Ingresa al menos un precio para actualizar.';
      });
      return;
    }

    Navigator.of(context).pop(
      BulkUpdateVariantPricesRequest(
        branchId: widget.branchId,
        salePrice1: p1,
        salePrice2: p2,
        salePrice3: p3,
        salePrice4: p4,
        salePrice5: p5,
        salePrice6: p6,
        onlyVariantIds:
            _onlySelected && widget.selectedVariantIds.isNotEmpty
                ? widget.selectedVariantIds
                : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection = widget.selectedVariantIds.isNotEmpty;

    return AlertDialog(
      title: const Text('Actualizar precios en lote'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasSelection) ...[
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment<bool>(
                        value: true,
                        label: Text(
                          'Seleccionadas (${widget.selectedVariantIds.length})',
                        ),
                      ),
                      ButtonSegment<bool>(
                        value: false,
                        label: Text('Todas (${widget.totalVariantsCount})'),
                      ),
                    ],
                    selected: {_onlySelected},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        setState(() => _onlySelected = selection.first);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  Text(
                    'Se aplicará a todas las variantes (${widget.totalVariantsCount}). '
                    'Deja en blanco los precios que no deseas modificar.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                ],
                for (var row = 0; row < 3; row++) ...[
                  if (row > 0) const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var col = 0; col < 2; col++) ...[
                        if (col > 0) const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _priceControllers[row * 2 + col],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: const [
                              DecimalTextInputFormatter(),
                            ],
                            decoration: InputDecoration(
                              labelText: 'Precio ${row * 2 + col + 1}',
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (value) {
                              final text =
                                  (value ?? '').trim().replaceAll(',', '');
                              if (text.isEmpty) return null;
                              final parsed = double.tryParse(text);
                              if (parsed == null || parsed < 0) {
                                return 'Monto inválido';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                if (_validationError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _validationError!,
                    style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                  ),
                ],
              ],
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
          onPressed: _submit,
          child: const Text('Aplicar precios'),
        ),
      ],
    );
  }
}
