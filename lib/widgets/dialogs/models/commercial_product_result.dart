import 'package:kardex_business/kardex_business.dart';

class CommercialProductResult {
  CommercialProductResult({
    required this.product,
    int defaultPriceLevel = 1,
    String preferredUnitType = 'min',
  }) {
    selectedPriceLevel = defaultPriceLevel;
    _newPrice = PriceConditionPolicy.priceForLevel(
      product.saleProfile,
      defaultPriceLevel,
    );

    int resolvedUnitIndex;
    if (preferredUnitType == "max" && product.wholesaleUnitIndex > 0) {
      resolvedUnitIndex = product.wholesaleUnitIndex;
    } else {
      resolvedUnitIndex = product.defaultUnitIndex;
    }

    if (product.extraUnits.isEmpty || resolvedUnitIndex > product.extraUnits.length) {
      resolvedUnitIndex = 0;
    }
    if (!product.showBasicUnit && product.extraUnits.isNotEmpty && resolvedUnitIndex == 0) {
      resolvedUnitIndex = 1;
    }

    selectedUnitIndex = resolvedUnitIndex;
    if (resolvedUnitIndex == 0) {
      conversionFactor = 1;
      selectedUnitName = product.unitName;
    } else {
      final extra = product.extraUnits[resolvedUnitIndex - 1];
      conversionFactor = extra.conversionFactor;
      selectedUnitName = extra.name;
    }
  }
  ProductInDbInBranch product;
  int _newPrice = 0;
  int selectedPriceLevel = 1;
  Discount? _selectedDiscount;
  DiscountType? _manualDiscountType;
  int _manualDiscountValue = 0;
  double _quantity = 0.0;
  bool _roundUpLineTotals = false;
  bool isManualPriceOverride = false;

  int _selectedUnitIndex = 0;
  int _conversionFactor = 1;
  String _selectedUnitName = '';
  String expirationDate = '';
  String batchCode = '';
  String uniqueId = '';

  int? _policySubTotal;
  int? _policyTotalDiscount;
  int? _policyTotal;
  int? _policyIva;

  int get baseQuantity => (_quantity * _conversionFactor).round();

  String get formattedQuantity => UnitConversionTool.formatQuantity(_quantity);

  bool get _roundingEnabled => _roundUpLineTotals && InvoiceRounding.isEnabled;

  double get quantity => _quantity;

  set quantity(double value) {
    if (_quantity == value) return;
    _quantity = value;
    _clearInvoiceTotals();
  }

  int get selectedUnitIndex => _selectedUnitIndex;

  set selectedUnitIndex(int value) {
    if (_selectedUnitIndex == value) return;
    _selectedUnitIndex = value;
    _clearInvoiceTotals();
  }

  int get conversionFactor => _conversionFactor;

  set conversionFactor(int value) {
    if (_conversionFactor == value) return;
    _conversionFactor = value;
    _clearInvoiceTotals();
  }

  String get selectedUnitName => _selectedUnitName;

  set selectedUnitName(String value) {
    if (_selectedUnitName == value) return;
    _selectedUnitName = value;
    _clearInvoiceTotals();
  }

  bool get roundUpLineTotals => _roundUpLineTotals;

  set roundUpLineTotals(bool value) {
    if (_roundUpLineTotals == value) return;
    _roundUpLineTotals = value;
    _clearInvoiceTotals();
  }

  Discount? get selectedDiscount => _selectedDiscount;

  set selectedDiscount(Discount? value) {
    if (identical(_selectedDiscount, value)) return;
    _selectedDiscount = value;
    _clearInvoiceTotals();
  }

  DiscountType? get manualDiscountType => _manualDiscountType;

  set manualDiscountType(DiscountType? value) {
    if (_manualDiscountType == value) return;
    _manualDiscountType = value;
    _clearInvoiceTotals();
  }

  int get manualDiscountValue => _manualDiscountValue;

  set manualDiscountValue(int value) {
    if (_manualDiscountValue == value) return;
    _manualDiscountValue = value;
    _clearInvoiceTotals();
  }

  int get subTotal {
    final overlay = _policySubTotal;
    if (overlay != null) return overlay;
    final raw = UnitConversionTool.calculateLineTotal(
      _newPrice,
      baseQuantity,
      priceUnitFactor: product.priceUnitFactor,
    );
    return _roundingEnabled ? InvoiceRounding.roundUpToWholeUnit(raw) : raw;
  }

  int get newPrice => _newPrice;

  set newPrice(int value) {
    _selectedDiscount = null;
    _manualDiscountType = null;
    _manualDiscountValue = 0;
    _newPrice = value;
    _clearInvoiceTotals();
  }

  /// Aplica una resolución de precio sin limpiar descuentos si ni el nivel ni
  /// el precio cambiaron, o si la resolución no debe aplicarse (`unchanged` / `manual`).
  SalePriceResolution applySalePriceResolution(SalePriceResolution resolution) {
    if (!resolution.shouldApply) return resolution;
    if (selectedPriceLevel != resolution.priceLevel || _newPrice != resolution.priceInCents) {
      selectedPriceLevel = resolution.priceLevel;
      newPrice = resolution.priceInCents;
    }
    return resolution;
  }

  void applyPredefinedDiscount(Discount? discount) {
    _selectedDiscount = discount;
    _manualDiscountType = null;
    _manualDiscountValue = 0;
    _clearInvoiceTotals();
  }

  void applyManualDiscount(DiscountType? type, int value) {
    _selectedDiscount = null;
    if (type == null || value <= 0) {
      _manualDiscountType = null;
      _manualDiscountValue = 0;
    } else {
      final maxAmount = type == DiscountType.amount ? subTotal : 100;
      _manualDiscountType = type;
      _manualDiscountValue = type == DiscountType.percentage ? value.clamp(0, 100) : value.clamp(0, maxAmount);
    }
    _clearInvoiceTotals();
  }

  void clearDiscount() {
    _selectedDiscount = null;
    _manualDiscountType = null;
    _manualDiscountValue = 0;
    _clearInvoiceTotals();
  }

  /// Tipo de descuento solicitado por el usuario (`percentage` / `amount`).
  ///
  /// No es el descuento calculado: es el valor que se envía a la policy.
  DiscountType? get requestedDiscountType {
    if (_manualDiscountType != null && _manualDiscountValue > 0) {
      return _manualDiscountType;
    }
    if (_selectedDiscount != null && _selectedDiscount!.percentValue > 0) {
      return DiscountType.percentage;
    }
    return null;
  }

  /// Valor solicitado del descuento (porcentaje 0..100 o monto en centavos).
  int get requestedDiscountValue {
    if (_manualDiscountType != null && _manualDiscountValue > 0) {
      return _manualDiscountValue;
    }
    return _selectedDiscount?.percentValue ?? 0;
  }

  DiscountType? get effectiveDiscountType => requestedDiscountType;

  int get discountPercent {
    if (_manualDiscountType == DiscountType.percentage && _manualDiscountValue > 0) {
      return _manualDiscountValue.clamp(0, 100);
    }
    if (_manualDiscountType == DiscountType.amount) {
      return 0;
    }
    return _selectedDiscount?.percentValue ?? 0;
  }

  int get totalDiscount {
    final overlay = _policyTotalDiscount;
    if (overlay != null) return overlay;
    final raw = DiscountType.calculateDiscountAmount(
      type: requestedDiscountType,
      discountValue: requestedDiscountValue,
      baseAmount: subTotal,
    );
    return _roundingEnabled ? InvoiceRounding.roundDownToWholeUnit(raw) : raw;
  }

  int get total {
    final overlay = _policyTotal;
    if (overlay != null) return overlay;
    return (subTotal - totalDiscount).clamp(0, subTotal);
  }

  /// IVA calculado por la capa fiscal sobre esta línea, si fue aplicado.
  int? get policyIva => _policyIva;

  void applyInvoiceTotals({
    required int subTotal,
    required int totalDiscount,
    required int total,
    int? iva,
  }) {
    final safeSubTotal = subTotal < 0 ? 0 : subTotal;
    _policySubTotal = safeSubTotal;
    _policyTotalDiscount = totalDiscount.clamp(0, safeSubTotal);
    _policyTotal = total.clamp(0, safeSubTotal);
    _policyIva = iva;
  }

  void clearInvoiceTotals() {
    _clearInvoiceTotals();
  }

  void _clearInvoiceTotals() {
    _policySubTotal = null;
    _policyTotalDiscount = null;
    _policyTotal = null;
    _policyIva = null;
  }

  CommercialProductResult copyWith({
    ProductInDbInBranch? product,
    int? newPrice,
    int? selectedPriceLevel,
    Discount? selectedDiscount,
    DiscountType? manualDiscountType,
    int? manualDiscountValue,
    double? quantity,
    int? selectedUnitIndex,
    int? conversionFactor,
    String? selectedUnitName,
    bool? roundUpLineTotals,
    bool? isManualPriceOverride,
    String? expirationDate,
    String? batchCode,
    String? uniqueId,
  }) {
    final result = CommercialProductResult(
      product: product ?? this.product,
      defaultPriceLevel: selectedPriceLevel ?? this.selectedPriceLevel,
    );

    result._roundUpLineTotals = roundUpLineTotals ?? _roundUpLineTotals;
    result.isManualPriceOverride = isManualPriceOverride ?? this.isManualPriceOverride;
    if (newPrice != null) {
      result.newPrice = newPrice;
    } else {
      result._newPrice = _newPrice;
    }

    result.selectedPriceLevel = selectedPriceLevel ?? this.selectedPriceLevel;

    if (selectedDiscount != null) {
      result._selectedDiscount = selectedDiscount;
    } else if (newPrice == null) {
      result._selectedDiscount = _selectedDiscount;
    }

    if (manualDiscountType != null) {
      result._manualDiscountType = manualDiscountType;
      result._manualDiscountValue = manualDiscountValue ?? _manualDiscountValue;
    } else if (newPrice == null && selectedDiscount == null) {
      result._manualDiscountType = _manualDiscountType;
      result._manualDiscountValue = _manualDiscountValue;
    }

    result._quantity = quantity ?? _quantity;
    result._selectedUnitIndex = selectedUnitIndex ?? _selectedUnitIndex;
    result._conversionFactor = conversionFactor ?? _conversionFactor;
    result._selectedUnitName = selectedUnitName ?? _selectedUnitName;
    result.expirationDate = expirationDate ?? this.expirationDate;
    result.batchCode = batchCode ?? this.batchCode;
    result.uniqueId = uniqueId ?? this.uniqueId;

    return result;
  }
}
