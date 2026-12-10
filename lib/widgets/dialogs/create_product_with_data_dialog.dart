import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/tools/uploaders/image_uploader.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_list/cubit/write_product_cubit.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/constants/feature_flags.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/widgets.dart';

Future<ProductInDbInBranch?> showCreateProductWithDataDialog(
  BuildContext context, {
  String? branchId,
}) async {
  final productRepo = context.read<ProductsRepository>();
  final unitRepo = context.read<UnitsRepository>();

  WriteProductCubit writeCubit;
  try {
    writeCubit = context.read<WriteProductCubit>();
  } catch (_) {
    writeCubit = WriteProductCubit(productRepo);
  }

  final widget = MultiRepositoryProvider(
    providers: [
      RepositoryProvider.value(value: productRepo),
      RepositoryProvider.value(value: unitRepo),
    ],
    child: BlocProvider.value(
      value: writeCubit,
      child: CreateProductWithDataDialog(branchId: branchId),
    ),
  );

  dynamic result;

  if (context.isMobile()) {
    result = await showModalBottomSheet(
      context: context,
      scrollControlDisabledMaxHeightRatio: 0.9,
      builder: (context) {
        return widget;
      },
    );
  } else {
    result = await showDialog(
      context: context,
      builder: (context) => widget,
    );
  }

  if (result is ProductInDbInBranch) {
    return result;
  }
  return null;
}

/// Construye `InventoryInfo` convirtiendo la cantidad, costo y precio capturados
/// en la unidad comercial por defecto del producto hacia unidad base y
/// `priceUnitFactor`.
InventoryInfo buildInitialInventoryInfo({
  required CreateProduct createProduct,
  required bool tracksInventory,
  required String quantityText,
  required String costText,
  required String priceText,
}) {
  final defaultFactor = UnitConversionTool.ensureSafeFactor(
    createProduct.defaultUnitFactor,
  );
  final priceUnitFactor = UnitConversionTool.ensureSafeFactor(
    createProduct.priceUnitFactor,
  );
  final parsedQty = double.tryParse(quantityText.trim().replaceAll(',', '.')) ?? 0.0;
  final baseQuantity = tracksInventory ? (parsedQty * defaultFactor).round() : 0;

  final costDouble = double.tryParse(costText.trim().replaceAll(',', '')) ?? 0.0;
  final priceDouble = double.tryParse(priceText.trim().replaceAll(',', '')) ?? 0.0;

  final commercialCostCents = NumberFormatter.convertFromDoubleToCents(costDouble);
  final commercialPriceCents = NumberFormatter.convertFromDoubleToCents(priceDouble);

  return InventoryInfo(
    quantity: baseQuantity,
    cost: UnitConversionTool.toStoredPriceOrCost(
      commercialCostCents,
      defaultFactor,
      priceUnitFactor: priceUnitFactor,
    ),
    price: UnitConversionTool.toStoredPriceOrCost(
      commercialPriceCents,
      defaultFactor,
      priceUnitFactor: priceUnitFactor,
    ),
  );
}

class CreateProductWithDataDialog extends StatefulWidget {
  const CreateProductWithDataDialog({super.key, this.branchId});

  final String? branchId;

  @override
  State<CreateProductWithDataDialog> createState() => _CreateProductWithDataDialogState();
}

class _CreateProductWithDataDialogState extends State<CreateProductWithDataDialog> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _creationMap = {};

  @override
  void initState() {
    super.initState();
    _creationMap['isActive'] = true;
    _creationMap['hasIva'] = false;
    _creationMap['altCode'] = "";
    _creationMap['name2'] = "";
    _creationMap['productType'] = ProductType.item.apiValue;
    _creationMap['trackExpirationAndBatchInInvoice'] = false;
    _creationMap['trackUniqueIdInSale'] = false;
    _creationMap['priceConditions'] = <Map<String, dynamic>>[];
    _creationMap['taxCategory'] = ProductTaxCategory.taxed.apiValue;
    _creationMap['customTaxRate'] = null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WriteProductCubit, WriteProductState>(
      listener: (context, state) async {
        if (state is WriteProductInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
        }

        if (state is WriteProductSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          context.pop(state.product);
        }

        if (state is WriteProductError) {
          LoadingDialogManager.closeLoadingDialog(context);
          DialogManager.showErrorDialog(context, state.error);
        }
      },
      child: Form(
        key: _formKey,
        child: _FormContent(
          formKey: _formKey,
          creationMap: _creationMap,
          branchId: widget.branchId,
        ),
      ),
    );
  }
}

class _FormContent extends StatefulWidget {
  const _FormContent({
    required this.formKey,
    required this.creationMap,
    this.branchId,
  });

  final GlobalKey<FormState> formKey;
  final Map<String, dynamic> creationMap;
  final String? branchId;

  @override
  State<_FormContent> createState() => _FormContentState();
}

class _FormContentState extends State<_FormContent> {
  late _WordChipTextController _tagController;
  late TextEditingController _quantityController;
  late TextEditingController _costController;
  late TextEditingController _priceController;
  late TextEditingController _unitController;
  late TextEditingController _codeController;
  late TextEditingController _altCodeController;
  late TextEditingController _name2Controller;
  late TextEditingController _customTaxRateController;

  ImageProvider? _currentImageProvider;
  Uint8List? _selectedImageBytes;
  bool _isImageDeleted = false;
  ProductType _selectedType = ProductType.item;

  @override
  void initState() {
    super.initState();
    _tagController = _WordChipTextController();
    _quantityController = TextEditingController(text: "0");
    _costController = TextEditingController(text: "0.00");
    _priceController = TextEditingController(text: "0.00");
    _unitController = TextEditingController();
    _codeController = TextEditingController();
    _altCodeController = TextEditingController();
    _name2Controller = TextEditingController(
      text: widget.creationMap['name2'] as String? ?? '',
    );
    _customTaxRateController = TextEditingController();
    widget.creationMap['productType'] = _selectedType.apiValue;
  }

  void _onTypeChanged(ProductType nextType) {
    setState(() {
      _selectedType = nextType;
      widget.creationMap['productType'] = nextType.apiValue;
      if (!nextType.tracksInventory) {
        _quantityController.text = "0";
        widget.creationMap['trackExpirationAndBatchInInvoice'] = false;
        widget.creationMap['trackUniqueIdInSale'] = false;
      }
      if (nextType == ProductType.service) {
        if (_unitController.text.trim().isEmpty) {
          _unitController.text = 'Servicio';
          widget.creationMap['unitName'] = 'Servicio';
        }
        widget.creationMap['extraUnits'] = const <ExtraUnit>[];
        widget.creationMap['defaultUnitIndex'] = 0;
        widget.creationMap['wholesaleUnitIndex'] = 0;
        widget.creationMap['priceUnitFactor'] = 1;
      }
    });
  }

  void _onScaleChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _tagController.dispose();
    _quantityController.dispose();
    _costController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    _codeController.dispose();
    _altCodeController.dispose();
    _name2Controller.dispose();
    _customTaxRateController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    widget.creationMap['unitName'] = _unitController.text.trim();
    widget.creationMap['productType'] = _selectedType.apiValue;
    if (!widget.formKey.currentState!.validate()) return;

    final writeCubit = context.read<WriteProductCubit>();
    final authCubit = getIt<AuthCubit>();

    try {
      String imageUrl = "";

      if (_isImageDeleted) {
        imageUrl = "";
      }

      if (_selectedImageBytes != null) {
        LoadingDialogManager.showLoadingDialog(context);
        try {
          imageUrl = await ImageUploader.uploadImage(
            bytes: _selectedImageBytes!,
            fileName: "product_${DateTime.now().millisecondsSinceEpoch}.jpg",
          );
        } finally {
          if (mounted) {
            LoadingDialogManager.closeLoadingDialog(context);
          }
        }
      }

      if (!mounted) return;

      widget.creationMap['image'] = imageUrl;

      final activeBranchId = widget.branchId ?? authCubit.currentBranchId;
      if (!_selectedType.tracksInventory) {
        widget.creationMap['branchId'] = activeBranchId;
      }

      final createProduct = CreateProduct.fromJson(widget.creationMap);

      final inventoryInfo = buildInitialInventoryInfo(
        createProduct: createProduct,
        tracksInventory: _selectedType.tracksInventory,
        quantityText: _quantityController.text,
        costText: _costController.text,
        priceText: _priceController.text,
      );

      final createProductWithData = CreateProductWithData(
        createProduct: createProduct,
        branchId: activeBranchId,
        inventoryInfo: inventoryInfo,
      );

      writeCubit.createProductWithData(createProductWithData);
    } catch (e) {
      if (mounted) {
        DialogManager.showErrorDialog(context, "Error al procesar el producto: $e");
      }
    }
  }

  void _onImageIntent(ImageSelectorIntent intent) {
    switch (intent) {
      case NewImageIntent():
        setState(() {
          _selectedImageBytes = intent.bytes;
          _currentImageProvider = MemoryImage(intent.bytes);
          _isImageDeleted = false;
        });
        break;
      case ChangeImageIntent():
        setState(() {
          _selectedImageBytes = intent.bytes;
          _currentImageProvider = MemoryImage(intent.bytes);
          _isImageDeleted = false;
        });
        break;
      case DeleteImageIntent():
        setState(() {
          _selectedImageBytes = null;
          _currentImageProvider = null;
          _isImageDeleted = true;
        });
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final unitsRepo = context.read<UnitsRepository>();
    final unitsMenuEntries = unitsRepo.units.map(
      (value) => DropdownMenuEntry<String>(
        value: value.name,
        label: value.name,
      ),
    );

    if (context.isMobile()) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Nuevo Producto con Datos"),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0.0,
        ),
        backgroundColor: Colors.white,
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          children: [
            _InnerContent(
              creationMap: widget.creationMap,
              branchId: widget.branchId,
              selectedType: _selectedType,
              onTypeChanged: _onTypeChanged,
              onScaleChanged: _onScaleChanged,
              unitsMenuEntries: unitsMenuEntries,
              tagController: _tagController,
              unitController: _unitController,
              codeController: _codeController,
              altCodeController: _altCodeController,
              name2Controller: _name2Controller,
              quantityController: _quantityController,
              costController: _costController,
              priceController: _priceController,
              customTaxRateController: _customTaxRateController,
              imageProvider: _currentImageProvider,
              onImageIntent: _onImageIntent,
            ),
            const SizedBox(height: 24),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                SizedBox(
                  height: 40,
                  child: PrimaryMenuButton(
                    onPressed: _submitForm,
                    label: const Text("Crear Producto"),
                  ),
                ),
                SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: () => context.pop(),
                    child: const Text("Cancelar"),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AlertDialog(
            constraints: const BoxConstraints(minWidth: 600),
            insetPadding: EdgeInsets.zero,
            title: const Text("Nuevo Producto con Datos"),
            actions: [
              OutlinedButton(
                onPressed: () => context.pop(),
                child: const Text("Cancelar"),
              ),
              PrimaryMenuButton(
                onPressed: _submitForm,
                label: const Text("Crear Producto"),
              ),
            ],
            content: _InnerContent(
              creationMap: widget.creationMap,
              branchId: widget.branchId,
              selectedType: _selectedType,
              onTypeChanged: _onTypeChanged,
              onScaleChanged: _onScaleChanged,
              unitsMenuEntries: unitsMenuEntries,
              tagController: _tagController,
              unitController: _unitController,
              codeController: _codeController,
              altCodeController: _altCodeController,
              name2Controller: _name2Controller,
              quantityController: _quantityController,
              costController: _costController,
              priceController: _priceController,
              customTaxRateController: _customTaxRateController,
              imageProvider: _currentImageProvider,
              onImageIntent: _onImageIntent,
            ),
          ),
        ],
      ),
    );
  }
}

class _InnerContent extends StatelessWidget {
  const _InnerContent({
    required this.creationMap,
    this.branchId,
    required this.selectedType,
    required this.onTypeChanged,
    required this.onScaleChanged,
    required this.unitsMenuEntries,
    required this.tagController,
    required this.unitController,
    required this.codeController,
    required this.altCodeController,
    required this.name2Controller,
    required this.quantityController,
    required this.costController,
    required this.priceController,
    required this.customTaxRateController,
    required this.imageProvider,
    required this.onImageIntent,
  });

  final Map<String, dynamic> creationMap;
  final String? branchId;
  final ProductType selectedType;
  final ValueChanged<ProductType> onTypeChanged;
  final VoidCallback onScaleChanged;
  final Iterable<DropdownMenuEntry<String>> unitsMenuEntries;
  final _WordChipTextController tagController;
  final TextEditingController unitController;
  final TextEditingController codeController;
  final TextEditingController altCodeController;
  final TextEditingController name2Controller;
  final TextEditingController quantityController;
  final TextEditingController costController;
  final TextEditingController priceController;
  final TextEditingController customTaxRateController;
  final ImageProvider? imageProvider;
  final void Function(ImageSelectorIntent intent) onImageIntent;

  int _resolveDefaultUnitFactor() {
    final rawExtras = creationMap['extraUnits'];
    final defaultIdx = (creationMap['defaultUnitIndex'] as num?)?.toInt() ?? 0;
    if (defaultIdx <= 0 || rawExtras is! List || rawExtras.isEmpty) {
      return 1;
    }
    final idx = defaultIdx - 1;
    if (idx < 0 || idx >= rawExtras.length) return 1;
    final entry = rawExtras[idx];
    if (entry is ExtraUnit) {
      return UnitConversionTool.ensureSafeFactor(entry.conversionFactor);
    }
    if (entry is Map) {
      final rawFactor = (entry['conversionFactor'] as num?)?.toInt() ?? 1;
      return UnitConversionTool.ensureSafeFactor(rawFactor);
    }
    return 1;
  }

  String _resolveDefaultUnitName() {
    final rawExtras = creationMap['extraUnits'];
    final defaultIdx = (creationMap['defaultUnitIndex'] as num?)?.toInt() ?? 0;
    if (defaultIdx > 0 && rawExtras is List && defaultIdx - 1 < rawExtras.length) {
      final entry = rawExtras[defaultIdx - 1];
      if (entry is ExtraUnit && entry.name.trim().isNotEmpty) {
        return entry.name.trim();
      }
      if (entry is Map) {
        final name = (entry['name'] as String?)?.trim() ?? '';
        if (name.isNotEmpty) return name;
      }
    }
    final baseName = unitController.text.trim();
    if (baseName.isNotEmpty) return baseName;
    return (creationMap['unitName'] as String?)?.trim() ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final authCubit = getIt<AuthCubit>();
    final branchName = authCubit.currentBranchName;
    final defaultUnitFactor = _resolveDefaultUnitFactor();
    final defaultUnitName = _resolveDefaultUnitName();
    final unitSuffix = defaultUnitName.isNotEmpty ? " ($defaultUnitName)" : "";
    final moneyUnitSuffix = defaultUnitName.isNotEmpty
        ? "${NumberFormatter.currencySymbol} / $defaultUnitName"
        : NumberFormatter.currencySymbol;

    return SizedBox(
      width: 350,
      child: Column(
        children: [
          Center(
            child: ImageSelectorWidget(
              image: imageProvider,
              width: 140,
              height: 140,
              placeholderText: selectedType.isService ? "Foto del servicio" : "Foto del producto",
              onIntent: onImageIntent,
            ),
          ),
          const SizedBox(height: 14),
          ProductTypeSelector(
            selectedType: selectedType,
            onChanged: onTypeChanged,
          ),
          const SizedBox(height: 14),
          TitleTextField(
            key: const ValueKey("product_name"),
            title: selectedType.isService ? "Nombre del Servicio*" : "Nombre del Producto*",
            textCapitalization: TextCapitalization.words,
            autofocus: true,
            onEditingComplete: () => FocusScope.of(context).nextFocus(),
            validator: (value) {
              if (value == null || value.trim().isEmpty) return "Campo requerido";
              creationMap['name'] = value.trim();
              return null;
            },
          ),
          const SizedBox(height: 8),
          TitleTextField(
            key: const ValueKey("product_brand"),
            textCapitalization: TextCapitalization.words,
            onEditingComplete: () => FocusScope.of(context).nextFocus(),
            title: selectedType.tracksInventory ? "Marca*" : "Marca (Opcional)",
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (selectedType.tracksInventory && trimmed.isEmpty) return "Campo requerido";
              creationMap['brandName'] = trimmed;
              return null;
            },
          ),
          if (context.watch<AppSettingsCubit>().policy.showProductName2Field) ...[
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final policy = context.watch<AppSettingsCubit>().policy;
                return TitleTextField(
                  key: const ValueKey("product_name2"),
                  controller: name2Controller,
                  textCapitalization: TextCapitalization.words,
                  onEditingComplete: () => FocusScope.of(context).nextFocus(),
                  title: "${policy.productName2Label} (Opcional)",
                  validator: (value) {
                    creationMap['name2'] = value?.trim() ?? "";
                    return null;
                  },
                );
              },
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Flexible(
                child: TitleTextField(
                  key: const ValueKey("product_code"),
                  tooltip: "El código es autogenerado si se deja vacío",
                  controller: codeController,
                  suffixIcon: BarcodeScannerIconButton(
                    iconSize: 18,
                    onScanned: (code) {
                      codeController.text = code;
                      creationMap['code'] = code;
                    },
                  ),
                  onEditingComplete: () => FocusScope.of(context).nextFocus(),
                  title: "Código",
                  validator: (value) {
                    if (value == null) return null;
                    creationMap['code'] = value.trim();
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: TitleTextField(
                  key: const ValueKey("product_alt_code"),
                  tooltip: "Código alternativo o de barras secundario",
                  controller: altCodeController,
                  suffixIcon: BarcodeScannerIconButton(
                    iconSize: 18,
                    onScanned: (code) {
                      altCodeController.text = code;
                      creationMap['altCode'] = code;
                    },
                  ),
                  onEditingComplete: () => FocusScope.of(context).nextFocus(),
                  title: "Código Alternativo",
                  validator: (value) {
                    creationMap['altCode'] = value?.trim() ?? "";
                    return null;
                  },
                ),
              ),
            ],
          ),
          if (!selectedType.isService) ...[
            const SizedBox(height: 12),
            _ExtraUnitsSection(
              creationMap: creationMap,
              onPresetApplied: (preset) {
                unitController.text = preset.baseUnit;
                creationMap['unitName'] = preset.baseUnit;
                onScaleChanged();
              },
            ),
          ],
          PriceConditionsSection(
            creationMap: creationMap,
            defaultUnitNameOverride: defaultUnitName,
            defaultUnitFactorOverride: defaultUnitFactor,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                child: UnitSelectorField(
                  controller: unitController,
                  onChanged: (name) => creationMap['unitName'] = name.trim(),
                  validator: (value) {
                    final text = unitController.text.trim();
                    if (text.isEmpty) {
                      return "Campo requerido";
                    }
                    creationMap['unitName'] = text;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: ProductCategorySelectorField(
                  initialCategoryName: creationMap['categoryName'] as String?,
                  onChanged: (name) => creationMap['categoryName'] = name ?? '',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TitleTextField(
            key: const ValueKey("product_tags"),
            controller: tagController,
            title: "Palabras Claves",
            maxLines: 2,
            onEditingComplete: () => FocusScope.of(context).nextFocus(),
            validator: (value) {
              if (value == null) return null;
              final tags = value.split(" ").map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              creationMap['tags'] = tags;
              return null;
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      selectedType.tracksInventory ? Icons.inventory_2_outlined : Icons.sell_outlined,
                      size: 18,
                      color: Colors.blue.shade700,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        selectedType.tracksInventory
                            ? "Inventario y Precio Inicial ($branchName)"
                            : "Precio y Costo de Referencia ($branchName)",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (selectedType.tracksInventory) ...[
                  QuantityField(
                    key: ValueKey("initial_quantity_$defaultUnitFactor"),
                    title: "Cantidad Inicial$unitSuffix*",
                    showTitle: true,
                    showButtons: false,
                    conversionFactor: defaultUnitFactor,
                    allowDecimals: defaultUnitFactor > 1,
                    min: 0.0,
                    controller: quantityController,
                    onChanged: (_) {},
                    validator: (val) {
                      final text = val?.trim() ?? "";
                      if (text.isEmpty) return "Campo requerido";
                      final parsed = double.tryParse(text.replaceAll(',', '.'));
                      if (parsed == null || parsed < 0) {
                        return "Debe ser un número >= 0";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Flexible(
                      child: TitleTextField(
                        key: const ValueKey("initial_cost"),
                        title: selectedType.tracksInventory
                            ? "Costo Unitario ($moneyUnitSuffix)*"
                            : "Costo Ref. (${NumberFormatter.currencySymbol})",
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [const DecimalTextInputFormatter()],
                        controller: costController,
                        validator: (val) {
                          if (!selectedType.tracksInventory && (val == null || val.trim().isEmpty)) {
                            return null;
                          }
                          if (val == null || val.trim().isEmpty) return "Requerido";
                          final d = double.tryParse(val.trim());
                          if (d == null || d < 0) return ">= 0";
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: TitleTextField(
                        key: const ValueKey("initial_price"),
                        title: "Precio Venta ($moneyUnitSuffix)*",
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [const DecimalTextInputFormatter()],
                        controller: priceController,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return "Requerido";
                          final d = double.tryParse(val.trim());
                          if (d == null || d < 0) return ">= 0";
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                AnimatedBuilder(
                  animation: costController,
                  builder: (context, _) {
                    final costVal =
                        double.tryParse(
                          costController.text.trim().replaceAll(',', ''),
                        ) ??
                        0.0;
                    if (costVal <= 0) {
                      return const SizedBox.shrink();
                    }
                    final suggestion = getIt<AppSettingsCubit>().policy.suggestedPriceFor(
                      costInCents: NumberFormatter.convertFromDoubleToCents(costVal),
                    );
                    if (suggestion == null) {
                      return const SizedBox.shrink();
                    }
                    final marginText = suggestion.marginPercent.toStringAsFixed(
                      suggestion.marginPercent.truncateToDouble() == suggestion.marginPercent ? 0 : 1,
                    );
                    final suggestedPriceText =
                        '${NumberFormatter.currencySymbol} ${(suggestion.priceInCents / 100).toStringAsFixed(2)}';

                    return Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome, size: 18, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Precio Sugerido (+$marginText%): $suggestedPriceText",
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                                Text(
                                  "Calculado sobre costo (${NumberFormatter.currencySymbol} ${costVal.toStringAsFixed(2)})",
                                  style: TextStyle(fontSize: 11, color: Colors.blue.shade700),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              textStyle: const TextStyle(color: Colors.white),
                            ),
                            onPressed: () {
                              priceController.text = (suggestion.priceInCents / 100).toStringAsFixed(2);
                            },
                            child: const Text("Usar Precio Sugerido", style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ProductFiscalFields(
            creationMap: creationMap,
            customTaxRateController: customTaxRateController,
          ),
          const SizedBox(height: 16),
          StatefulBuilder(
            builder: (context, setState) {
              return SwitchListTile(
                value: creationMap['hasIva'] ?? false,
                tileColor: Colors.grey.shade100,
                title: const Text("IVA"),
                onChanged: (value) {
                  creationMap['hasIva'] = value;
                  setState(() {});
                },
              );
            },
          ),
          StatefulBuilder(
            builder: (context, setState) {
              return SwitchListTile(
                value: creationMap['isActive'] ?? true,
                tileColor: Colors.grey.shade100,
                title: const Text("Activo"),
                onChanged: (value) {
                  creationMap['isActive'] = value;
                  setState(() {});
                },
              );
            },
          ),
          Builder(
            builder: (context) {
              final policy = context.watch<AppSettingsCubit>().policy;
              if (!selectedType.tracksInventory ||
                  (!policy.showProductExpirationAndBatchToggle &&
                      !policy.showProductUniqueIdToggle)) {
                return const SizedBox.shrink();
              }
              return Column(
                children: [
                  if (policy.showProductExpirationAndBatchToggle)
                    StatefulBuilder(
                      builder: (context, setState) {
                        return SwitchListTile(
                          value: creationMap['trackExpirationAndBatchInInvoice'] ?? false,
                          tileColor: Colors.grey.shade100,
                          title: const Text("Vencimiento y Lote en facturas"),
                          onChanged: (value) {
                            creationMap['trackExpirationAndBatchInInvoice'] = value;
                            setState(() {});
                          },
                        );
                      },
                    ),
                  if (policy.showProductUniqueIdToggle) ...[
                    StatefulBuilder(
                      builder: (context, setState) {
                        return SwitchListTile(
                          value: creationMap['trackUniqueIdInSale'] ?? false,
                          tileColor: Colors.grey.shade100,
                          title: Text("Usar ${policy.saleUniqueIdLabel} en ventas"),
                          onChanged: (value) {
                            creationMap['trackUniqueIdInSale'] = value;
                            setState(() {});
                          },
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(
                        "Solo para productos que se venden por unidad base "
                        "(ej. teléfono, auto, equipo con serie). No lo actives "
                        "para productos por peso, volumen, caja o fracción; "
                        "para esos usa Lote y Vencimiento.",
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ExtraUnitsSection extends StatefulWidget {
  const _ExtraUnitsSection({
    required this.creationMap,
    this.onPresetApplied,
  });

  final Map<String, dynamic> creationMap;
  final ValueChanged<BaseUnitScale>? onPresetApplied;

  @override
  State<_ExtraUnitsSection> createState() => _ExtraUnitsSectionState();
}

class _ExtraUnitsSectionState extends State<_ExtraUnitsSection> {
  final List<ExtraUnit> _extraUnits = [];
  int _defaultUnitIndex = 0;
  int _wholesaleUnitIndex = 0;
  int _priceUnitFactor = 1;
  bool _showBasicUnit = true;

  @override
  void initState() {
    super.initState();
    final rawFactor = (widget.creationMap['priceUnitFactor'] as num?)?.toInt() ?? 1;
    _priceUnitFactor = rawFactor < 1 ? 1 : rawFactor;
    _showBasicUnit = widget.creationMap['showBasicUnit'] as bool? ?? true;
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

  Future<bool> _confirmBaseUnitChange(String currentBaseUnit, String newBaseUnit) {
    return DialogManager.confirmActionDialog(
      context,
      'Se cambiará la unidad base del producto de "$currentBaseUnit" a "$newBaseUnit". '
      'El stock existente no se convierte automáticamente.',
    );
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

  Future<void> _applyPreset() async {
    final preset = await showUnitScalePresetSelectorDialog(context);
    if (preset == null) return;
    if (!mounted) return;

    final currentBaseUnit = widget.creationMap['unitName'] as String? ?? '';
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
                final currentBaseUnit = widget.creationMap['unitName'] as String? ?? '';
                final result = await showProductExtraUnitsEditor(
                  context,
                  initialExtraUnits: _extraUnits,
                  initialDefaultUnitIndex: _defaultUnitIndex,
                  initialWholesaleUnitIndex: _wholesaleUnitIndex,
                  initialPriceUnitFactor: _priceUnitFactor,
                  baseUnitName: currentBaseUnit,
                  initialShowBasicUnit: _showBasicUnit,
                );

                if (result != null) {
                  if (!mounted) return;

                  final resultBaseUnit = result.baseUnitName.trim();
                  final effectiveBaseUnit = resultBaseUnit.isEmpty ? currentBaseUnit : resultBaseUnit;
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

class _WordChipTextController extends TextEditingController {
  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final List<TextSpan> children = [];
    final regex = RegExp(r"(\S+\s)");

    final chipStyle = TextStyle(
      backgroundColor: Colors.green.withValues(alpha: 0.4),
      color: Colors.green.shade900,
      fontWeight: FontWeight.bold,
    );

    text.splitMapJoin(
      regex,
      onMatch: (Match match) {
        final wordWithSpace = match.group(0)!;
        final word = wordWithSpace.trim();

        children.add(
          TextSpan(text: word, style: chipStyle),
        );

        children.add(
          TextSpan(text: ' ', style: style),
        );

        return '';
      },
      onNonMatch: (String text) {
        children.add(TextSpan(text: text, style: style));
        return '';
      },
    );

    return TextSpan(style: style, children: children);
  }
}
