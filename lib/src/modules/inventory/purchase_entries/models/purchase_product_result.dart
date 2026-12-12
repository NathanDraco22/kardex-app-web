import 'package:kardex_business/kardex_business.dart';

/// Estado editable de una línea de compra mientras se captura en el diálogo.
///
/// Mantiene cantidades y costos en la **unidad seleccionada** para que los
/// campos de la UI sean legibles. Al serializar convierte a unidades base y a
/// centavos por unidad de precio con [UnitConversionTool].
class PurchaseProductResult {
  PurchaseProductResult({
    required this.product,
    required this.settings,
    this.invoiceDiscountPercent = 0,
    this.additionalDiscountPercent = 0,
    this.taxName = 'IVA',
    this.taxRate = 0,
    this.applyTax = false,
    int defaultPriceLevel = 1,
    int? selectedUnitIndex,
    int? conversionFactor,
    String? selectedUnitName,
    this.quantity = 0,
    this.bonusQuantity = 0,
    int? displayUnitCost,
    double? displayUnitCostDecimal,
    double? preciseStoredUnitCostDecimal,
    this.discountType = PurchaseDiscountType.none,
    this.discountValue = 0,
    int? selectedPriceLevel,
    int? displaySalePrice,
    int? updatedSalePrice,
    this.salePriceEdited = false,
    this.expirationDate,
  })  : policy = PurchaseEntryFeaturePolicy(settings),
        selectedUnitIndex = selectedUnitIndex ?? product.defaultUnitIndex,
        conversionFactor = UnitConversionTool.ensureSafeFactor(
          conversionFactor ?? product.defaultUnitFactor,
        ),
        selectedUnitName = selectedUnitName ?? product.defaultUnitName,
        selectedPriceLevel = selectedPriceLevel ?? defaultPriceLevel {
    final factor = this.conversionFactor;
    if (preciseStoredUnitCostDecimal != null) {
      _preciseStoredUnitCostDecimal = PurchaseEntryPricingPolicy.normalizeCostDecimal(
        preciseStoredUnitCostDecimal,
      );
    }
    if (displayUnitCostDecimal != null) {
      _displayUnitCostDecimal =
          displayUnitCostDecimal < 0 ? 0.0 : displayUnitCostDecimal;
    } else if (displayUnitCost != null) {
      _displayUnitCostDecimal =
          displayUnitCost < 0 ? 0.0 : displayUnitCost.toDouble();
    }
    final storedPrice =
        updatedSalePrice ?? storedSalePriceForLevel(this.selectedPriceLevel);
    this.displaySalePrice = displaySalePrice ??
        UnitConversionTool.toDisplayPriceOrCost(
          storedPrice,
          factor,
          priceUnitFactor: product.priceUnitFactor,
        );
  }

  final ProductInDbInBranch product;
  final PurchaseEntrySettings settings;
  final PurchaseEntryFeaturePolicy policy;

  /// Descuentos globales vigentes del header; se actualizan cuando cambian en
  /// el formulario para recalcular el costo de inventario en vivo.
  double invoiceDiscountPercent;
  double additionalDiscountPercent;

  /// Impuesto configurado en AppSettings (nombre y tasa %) y bandera por línea.
  final String taxName;
  final double taxRate;
  bool applyTax;

  int selectedUnitIndex;
  int conversionFactor;
  String selectedUnitName;
  double quantity;
  double bonusQuantity;

  /// Costo de compra por la unidad seleccionada, en centavos decimales.
  double _displayUnitCostDecimal = 0.0;

  /// Costo almacenado con precisión completa (4 decimales de centavo) preservado
  /// al alternar unidades sin editar el costo, para evitar pérdida por redondeo.
  double? _preciseStoredUnitCostDecimal;

  double get displayUnitCostDecimal => _displayUnitCostDecimal;
  set displayUnitCostDecimal(double value) {
    _preciseStoredUnitCostDecimal = null;
    _displayUnitCostDecimal = (!value.isFinite || value < 0) ? 0.0 : value;
  }

  /// Costo de compra por la unidad seleccionada, en centavos.
  int get displayUnitCost =>
      PurchaseEntryPricingPolicy.costDecimalToCents(_displayUnitCostDecimal);
  set displayUnitCost(int value) {
    _preciseStoredUnitCostDecimal = null;
    _displayUnitCostDecimal = value < 0 ? 0.0 : value.toDouble();
  }

  PurchaseDiscountType discountType;
  int discountValue;

  /// Nivel de precio `1..6` usado por el precio de venta "de paso".
  int selectedPriceLevel;

  /// Precio de venta mostrado por la unidad seleccionada, en centavos.
  int displaySalePrice = 0;

  /// `true` si el usuario modificó el precio mostrado respecto al perfil.
  bool salePriceEdited;

  DateTime? expirationDate;

  bool get allowsBonus => policy.allowsBonus;
  bool get allowsSalePriceUpdate => policy.allowsSalePriceUpdate;

  bool get isSuperiorUnit => selectedUnitIndex > product.defaultUnitIndex;

  bool get isContinuousDecimalScale =>
      PurchaseEntryPricingPolicy.isContinuousDecimalScale(
        baseUnitName: product.unitName,
        priceUnitFactor: product.priceUnitFactor,
      );

  bool get showsBothEffectiveCosts =>
      product.priceUnitFactor > 1 &&
      conversionFactor != product.priceUnitFactor;

  double get storedUnitCostDecimal =>
      _preciseStoredUnitCostDecimal ??
      PurchaseEntryPricingPolicy.toStoredCostDecimal(
        _displayUnitCostDecimal,
        conversionFactor,
        priceUnitFactor: product.priceUnitFactor,
      );

  int get storedUnitCost =>
      PurchaseEntryPricingPolicy.costDecimalToCents(storedUnitCostDecimal);

  int get baseQuantity => UnitConversionTool.toBaseQuantity(
        quantity,
        conversionFactor,
      );

  int get baseBonusQuantity => allowsBonus
      ? UnitConversionTool.toBaseQuantity(bonusQuantity, conversionFactor)
      : 0;

  int get storedDiscountValue {
    return switch (discountType) {
      PurchaseDiscountType.amount => discountValue,
      _ => discountValue,
    };
  }

  /// Basis points de descuento global que afectan el costo de inventario.
  ({int invoice, int additional}) get _costBasisPoints {
    final resolved = PurchaseEntryPricingPolicy.resolveDiscountBasisPoints(
      invoiceDiscountPercent: invoiceDiscountPercent,
      additionalDiscountPercent: additionalDiscountPercent,
      allowsInvoiceDiscount: policy.allowsInvoiceDiscount,
      allowsAdditionalDiscount: policy.allowsAdditionalDiscount,
      appliesGlobalDiscountsToCost: policy.appliesGlobalDiscountsToCost,
    );
    return (
      invoice: resolved.costInvoiceBasisPoints,
      additional: resolved.costAdditionalBasisPoints,
    );
  }

  /// Porcentaje de descuento en factura aplicado efectivamente al costo (`0` si no aplica).
  double get appliedCostInvoiceDiscountPercent => _costBasisPoints.invoice / 100.0;

  /// Porcentaje de descuento adicional aplicado efectivamente al costo (`0` si no aplica).
  double get appliedCostAdditionalDiscountPercent =>
      _costBasisPoints.additional / 100.0;

  int get _taxBasisPoints =>
      applyTax ? toPurchaseEntryBasisPoints(taxRate) : 0;

  String get taxDisplayLabel =>
      '${AppTaxLabel.normalizeName(taxName)} (${AppTaxLabel.formatRate(taxRate)}%)';

  PurchaseEntryLineCalculation get calculation {
    final costBp = _costBasisPoints;
    return PurchaseEntryPricingPolicy.calculateLine(
      cost: storedUnitCost,
      costDecimal: storedUnitCostDecimal > 0 ? storedUnitCostDecimal : null,
      quantity: baseQuantity,
      bonusQuantity: baseBonusQuantity,
      priceUnitFactor: product.priceUnitFactor,
      discountType: discountType.name,
      discountValue: storedDiscountValue,
      invoiceBasisPoints: costBp.invoice,
      additionalBasisPoints: costBp.additional,
      taxBasisPoints: _taxBasisPoints,
    );
  }

  int get grossSubtotal => calculation.grossSubtotal;
  int get discountAmount => calculation.discountAmount;
  int get netLineTotal => calculation.netLineTotal;
  int get taxAmount => calculation.taxAmount;
  int get lineTotalWithTax => netLineTotal + taxAmount;
  int get finalLineTotal => calculation.finalLineTotal;
  int get totalQuantity => calculation.totalQuantity;
  int get effectiveBaseUnitCost => calculation.effectiveBaseUnitCost;
  int get effectivePriceUnitCost => calculation.effectivePriceUnitCost;

  /// Costo efectivo por la unidad seleccionada, calculado desde el total.
  int get displayEffectiveCost => PurchaseEntryPricingPolicy.displayEffectiveCost(
        finalLineTotal: finalLineTotal,
        totalQuantityBase: totalQuantity,
        conversionFactor: conversionFactor,
      );

  /// Costos efectivos a mostrar: principal, secundario cuando difiere y la
  /// unidad seleccionada cuando no coincide con ninguno de los dos.
  List<PurchaseEffectiveCostPresentation> get effectiveCostPresentations =>
      PurchaseEntryPricingPolicy.effectiveCostPresentations(
        finalLineTotal: finalLineTotal,
        totalQuantityBase: totalQuantity,
        conversionFactor: conversionFactor,
        priceUnitFactor: product.priceUnitFactor,
        baseUnitName: product.unitName,
        priceUnitName: product.priceUnitName,
        selectedUnitName: selectedUnitName,
      );

  bool get hasValidQuantity => baseQuantity > 0;
  bool get hasValidCost =>
      storedUnitCostDecimal > 0 && (baseQuantity <= 0 || grossSubtotal > 0);

  String get baseUnitLabel {
    final name = product.unitName.trim();
    return name.isEmpty ? 'unidad base' : name;
  }

  String get priceUnitLabel {
    final name = product.priceUnitName.trim();
    return name.isEmpty ? baseUnitLabel : name;
  }

  String get selectedUnitLabel {
    final name = selectedUnitName.trim();
    return name.isEmpty ? baseUnitLabel : name;
  }

  /// Costo que se muestra como principal según el tipo de escala.
  int get primaryEffectiveCost => isContinuousDecimalScale
      ? effectivePriceUnitCost
      : effectiveBaseUnitCost;

  String get primaryEffectiveCostLabel => isContinuousDecimalScale
      ? priceUnitLabel
      : baseUnitLabel;

  int storedSalePriceForLevel(int level) {
    return switch (level) {
      2 => product.saleProfile.salePrice2,
      3 => product.saleProfile.salePrice3,
      4 => product.saleProfile.salePrice4,
      5 => product.saleProfile.salePrice5,
      6 => product.saleProfile.salePrice6,
      _ => product.saleProfile.salePrice,
    };
  }

  int get previousSalePrice => storedSalePriceForLevel(selectedPriceLevel);

  int? get updatedSalePrice {
    if (!allowsSalePriceUpdate || !salePriceEdited) return null;
    final stored = UnitConversionTool.toStoredPriceOrCost(
      displaySalePrice,
      conversionFactor,
      priceUnitFactor: product.priceUnitFactor,
    );
    return stored > 0 ? stored : null;
  }

  int get storedSalePriceForSelectedLevel => updatedSalePrice ?? previousSalePrice;

  int? get expirationDateInMillis => expirationDate?.millisecondsSinceEpoch;

  void setSelectedUnit({
    required int unitIndex,
    required int newConversionFactor,
    required String unitName,
  }) {
    final storedCostDec = storedUnitCostDecimal;
    final storedSale = UnitConversionTool.toStoredPriceOrCost(
      displaySalePrice,
      conversionFactor,
      priceUnitFactor: product.priceUnitFactor,
    );
    final baseQty = baseQuantity;
    final baseBonus = UnitConversionTool.toBaseQuantity(
      bonusQuantity,
      conversionFactor,
    );

    selectedUnitIndex = unitIndex;
    conversionFactor = UnitConversionTool.ensureSafeFactor(newConversionFactor);
    selectedUnitName = unitName;
    quantity = UnitConversionTool.toDisplayQuantity(baseQty, conversionFactor)
        .toDouble();
    bonusQuantity =
        UnitConversionTool.toDisplayQuantity(baseBonus, conversionFactor)
            .toDouble();
    _preciseStoredUnitCostDecimal = storedCostDec;
    _displayUnitCostDecimal = PurchaseEntryPricingPolicy.toDisplayCostDecimal(
      storedCostDec,
      conversionFactor,
      priceUnitFactor: product.priceUnitFactor,
    );
    displaySalePrice = UnitConversionTool.toDisplayPriceOrCost(
      storedSale,
      conversionFactor,
      priceUnitFactor: product.priceUnitFactor,
    );
  }

  void selectPriceLevel(int level) {
    selectedPriceLevel = level;
    displaySalePrice = UnitConversionTool.toDisplayPriceOrCost(
      storedSalePriceForLevel(level),
      conversionFactor,
      priceUnitFactor: product.priceUnitFactor,
    );
    salePriceEdited = false;
  }

  void markSalePriceEdited(int displayCents) {
    displaySalePrice = displayCents;
    salePriceEdited = true;
  }

  /// Actualiza los descuentos globales del header que afectan el costo.
  void updateHeaderDiscounts({
    required double invoiceDiscountPercent,
    required double additionalDiscountPercent,
  }) {
    this.invoiceDiscountPercent = invoiceDiscountPercent;
    this.additionalDiscountPercent = additionalDiscountPercent;
  }

  /// Copia profunda del estado editable para que cancelar el diálogo no
  /// modifique la línea ya cargada en el formulario.
  PurchaseProductResult copy() {
    return PurchaseProductResult(
      product: product,
      settings: settings,
      invoiceDiscountPercent: invoiceDiscountPercent,
      additionalDiscountPercent: additionalDiscountPercent,
      taxName: taxName,
      taxRate: taxRate,
      applyTax: applyTax,
      defaultPriceLevel: selectedPriceLevel,
      selectedUnitIndex: selectedUnitIndex,
      conversionFactor: conversionFactor,
      selectedUnitName: selectedUnitName,
      quantity: quantity,
      bonusQuantity: bonusQuantity,
      displayUnitCostDecimal: _displayUnitCostDecimal,
      preciseStoredUnitCostDecimal: _preciseStoredUnitCostDecimal,
      discountType: discountType,
      discountValue: discountValue,
      selectedPriceLevel: selectedPriceLevel,
      displaySalePrice: displaySalePrice,
      updatedSalePrice: updatedSalePrice,
      salePriceEdited: salePriceEdited,
      expirationDate: expirationDate,
    );
  }

  CreatePurchaseEntryItem toCreateItem() {
    return CreatePurchaseEntryItem(
      productId: product.id,
      unitName: selectedUnitName,
      conversionFactor: conversionFactor,
      quantity: baseQuantity,
      bonusQuantity: baseBonusQuantity,
      cost: storedUnitCost,
      costDecimal: storedUnitCostDecimal > 0 ? storedUnitCostDecimal : null,
      discountType: discountType,
      discountValue: discountValue,
      applyTax: applyTax,
      selectedPriceLevel: selectedPriceLevel,
      updatedSalePrice: updatedSalePrice,
      expirationDate: expirationDateInMillis,
    );
  }

  /// Reconstruye el estado editable desde una línea persistida.
  static PurchaseProductResult fromPersisted({
    required ProductInDbInBranch product,
    required PurchaseEntryItem item,
    required PurchaseEntrySettings settings,
    double invoiceDiscountPercent = 0,
    double additionalDiscountPercent = 0,
    String taxName = 'IVA',
    double taxRate = 0,
  }) {
    final factor = UnitConversionTool.ensureSafeFactor(item.conversionFactor);
    final unitIndex = _resolveUnitIndex(product, item.unitName, factor);
    final persistedUpdatedPrice =
        item.updatedSalePrice != null && item.updatedSalePrice! > 0
            ? item.updatedSalePrice
            : null;
    return PurchaseProductResult(
      product: product,
      settings: settings,
      invoiceDiscountPercent: invoiceDiscountPercent,
      additionalDiscountPercent: additionalDiscountPercent,
      taxName: taxName,
      taxRate: taxRate,
      applyTax: item.applyTax,
      defaultPriceLevel: item.selectedPriceLevel,
      selectedUnitIndex: unitIndex,
      conversionFactor: factor,
      selectedUnitName: item.unitName ?? product.unitName,
      quantity:
          UnitConversionTool.toDisplayQuantity(item.quantity, factor).toDouble(),
      bonusQuantity: UnitConversionTool.toDisplayQuantity(
        item.bonusQuantity,
        factor,
      ).toDouble(),
      displayUnitCost: item.costDecimal != null
          ? null
          : UnitConversionTool.toDisplayPriceOrCost(
              item.cost,
              factor,
              priceUnitFactor: product.priceUnitFactor,
            ),
      displayUnitCostDecimal: item.costDecimal != null
          ? PurchaseEntryPricingPolicy.toDisplayCostDecimal(
              item.costDecimal!,
              factor,
              priceUnitFactor: product.priceUnitFactor,
            )
          : null,
      preciseStoredUnitCostDecimal: item.costDecimal,
      discountType: item.discountType,
      discountValue: item.discountValue,
      selectedPriceLevel: item.selectedPriceLevel,
      updatedSalePrice: persistedUpdatedPrice,
      salePriceEdited: persistedUpdatedPrice != null,
      expirationDate: item.expirationDate == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(item.expirationDate!),
    );
  }

  static int _resolveUnitIndex(
    ProductInDbInBranch product,
    String? unitName,
    int factor,
  ) {
    if (unitName == null || unitName == product.unitName) return 0;
    for (var index = 0; index < product.extraUnits.length; index++) {
      final extra = product.extraUnits[index];
      if (extra.name == unitName && extra.conversionFactor == factor) {
        return index + 1;
      }
    }
    return 0;
  }
}
