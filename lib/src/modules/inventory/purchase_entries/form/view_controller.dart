import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

import '../models/purchase_product_result.dart';

/// Estado de la pantalla de creación/edición de una entrada por compra.
///
/// Es dueño del header y de las líneas. La vista lo consume vía
/// [PurchaseEntryMediator]; el cubit de escritura solo recibe DTOs.
class PurchaseEntryViewController extends ChangeNotifier {
  PurchaseEntryViewController({
    required this.settings,
    this.taxName = 'IVA',
    this.taxRate = 15.0,
  });

  final PurchaseEntrySettings settings;
  final String taxName;
  final double taxRate;

  SupplierInDb? _selectedSupplier;
  String? _docNumber;
  String _supplierDocNumber = '';
  DateTime? _docDate = DateTime.now();
  PurchasePaymentType _paymentType = PurchasePaymentType.credit;
  bool _useKardex = true;
  bool _registerAsExpense = false;
  double _invoiceDiscountPercent = 0;
  double _additionalDiscountPercent = 0;
  String _observations = '';
  final List<PurchaseProductResult> _rows = [];
  int _sessionId = 0;

  PurchaseEntryFeaturePolicy get policy =>
      PurchaseEntryFeaturePolicy(settings);

  SupplierInDb? get selectedSupplier => _selectedSupplier;
  set selectedSupplier(SupplierInDb? value) {
    if (_selectedSupplier?.id == value?.id) return;
    _selectedSupplier = value;
    notifyListeners();
  }

  String? get docNumber => _docNumber;
  set docNumber(String? value) {
    _docNumber = value;
    notifyListeners();
  }

  String get supplierDocNumber => _supplierDocNumber;
  set supplierDocNumber(String value) {
    if (_supplierDocNumber == value) return;
    _supplierDocNumber = value;
    notifyListeners();
  }

  DateTime? get docDate => _docDate;
  set docDate(DateTime? value) {
    if (_docDate == value) return;
    _docDate = value;
    notifyListeners();
  }

  PurchasePaymentType get paymentType => _paymentType;
  set paymentType(PurchasePaymentType value) {
    if (_paymentType == value) return;
    _paymentType = value;
    notifyListeners();
  }

  bool get useKardex => _useKardex;
  set useKardex(bool value) {
    if (_useKardex == value) return;
    _useKardex = value;
    notifyListeners();
  }

  bool get registerAsExpense => _registerAsExpense;
  set registerAsExpense(bool value) {
    if (_registerAsExpense == value) return;
    _registerAsExpense = value;
    notifyListeners();
  }

  double get invoiceDiscountPercent => _invoiceDiscountPercent;
  set invoiceDiscountPercent(double value) {
    final safe = policy.allowsInvoiceDiscount ? value.clamp(0, 100) : 0;
    if (_invoiceDiscountPercent == safe) return;
    _invoiceDiscountPercent = safe.toDouble();
    _syncRowDiscounts();
    notifyListeners();
  }

  double get additionalDiscountPercent => _additionalDiscountPercent;
  set additionalDiscountPercent(double value) {
    final safe = policy.allowsAdditionalDiscount ? value.clamp(0, 100) : 0;
    if (_additionalDiscountPercent == safe) return;
    _additionalDiscountPercent = safe.toDouble();
    _syncRowDiscounts();
    notifyListeners();
  }

  String get observations => _observations;
  set observations(String value) {
    if (_observations == value) return;
    _observations = value;
    notifyListeners();
  }

  List<PurchaseProductResult> get rows => List.unmodifiable(_rows);

  int get productCount => _rows.length;

  bool get hasItems => _rows.isNotEmpty;

  bool get hasAnyData =>
      _selectedSupplier != null ||
      _rows.isNotEmpty ||
      _supplierDocNumber.trim().isNotEmpty ||
      _observations.trim().isNotEmpty;

  Key get formKey => ValueKey(_sessionId);

  void _syncRowDiscounts() {
    for (final row in _rows) {
      row.updateHeaderDiscounts(
        invoiceDiscountPercent: _invoiceDiscountPercent,
        additionalDiscountPercent: _additionalDiscountPercent,
      );
    }
  }

  bool containsProduct(String productId) {
    return _rows.any((row) => row.product.id == productId);
  }

  PurchaseProductResult? rowForProduct(String productId) {
    for (final row in _rows) {
      if (row.product.id == productId) return row;
    }
    return null;
  }

  void addOrReplaceRow(PurchaseProductResult result) {
    final index = _rows.indexWhere(
      (row) => row.product.id == result.product.id,
    );
    result.updateHeaderDiscounts(
      invoiceDiscountPercent: _invoiceDiscountPercent,
      additionalDiscountPercent: _additionalDiscountPercent,
    );
    if (index == -1) {
      _rows.add(result);
    } else {
      _rows[index] = result;
    }
    notifyListeners();
  }

  void removeRow(PurchaseProductResult result) {
    if (!_rows.remove(result)) return;
    notifyListeners();
  }

  ({int invoiceBasisPoints, int additionalBasisPoints}) get financialBasisPoints {
    final resolved = PurchaseEntryPricingPolicy.resolveDiscountBasisPoints(
      invoiceDiscountPercent: _invoiceDiscountPercent,
      additionalDiscountPercent: _additionalDiscountPercent,
      allowsInvoiceDiscount: policy.allowsInvoiceDiscount,
      allowsAdditionalDiscount: policy.allowsAdditionalDiscount,
      appliesGlobalDiscountsToCost: policy.appliesGlobalDiscountsToCost,
    );
    return (
      invoiceBasisPoints: resolved.invoiceBasisPoints,
      additionalBasisPoints: resolved.additionalBasisPoints,
    );
  }

  String get taxDisplayLabel =>
      '${AppTaxLabel.normalizeName(taxName)} (${AppTaxLabel.formatRate(taxRate)}%)';

  PurchaseEntryTotalsCalculation get totals {
    final basis = financialBasisPoints;
    return PurchaseEntryPricingPolicy.calculateTotals(
      _rows.map((row) => row.netLineTotal).toList(growable: false),
      invoiceBasisPoints: basis.invoiceBasisPoints,
      additionalBasisPoints: basis.additionalBasisPoints,
      applyTaxFlags: _rows.map((row) => row.applyTax).toList(growable: false),
      taxBasisPoints: toPurchaseEntryBasisPoints(taxRate),
    );
  }

  int get itemsSubtotal => totals.itemsSubtotal;
  int get invoiceDiscountAmount => totals.invoiceDiscountAmount;
  int get additionalDiscountAmount => totals.additionalDiscountAmount;
  int get taxAmount => totals.taxAmount;
  int get total => totals.total;

  bool get hasInvalidLine =>
      _rows.any((row) => !row.hasValidQuantity || !row.hasValidCost);

  bool get _hasInvalidDiscountPercentage {
    if (policy.allowsInvoiceDiscount &&
        (_invoiceDiscountPercent < 0 || _invoiceDiscountPercent > 100)) {
      return true;
    }
    if (policy.allowsAdditionalDiscount &&
        (_additionalDiscountPercent < 0 || _additionalDiscountPercent > 100)) {
      return true;
    }
    return false;
  }

  String? get validationMessage {
    if (_selectedSupplier == null) {
      return 'Selecciona el proveedor de la compra.';
    }
    if (_docDate == null) return 'Selecciona la fecha del documento.';
    if (_rows.isEmpty) return 'Agrega al menos un producto a la compra.';
    if (hasInvalidLine) {
      return 'Cada línea debe tener cantidad y costo mayores a 0.';
    }
    if (_hasInvalidDiscountPercentage) {
      return 'Los descuentos globales deben estar entre 0 y 100.';
    }
    final duplicated = _rows.map((row) => row.product.id).toSet();
    if (duplicated.length != _rows.length) {
      return 'La compra contiene productos duplicados.';
    }
    if (_registerAsExpense && total <= 0) {
      return 'No se puede registrar un gasto con total 0.';
    }
    return null;
  }

  bool get canSave => validationMessage == null;

  /// Carga una compra pendiente en el formulario.
  ///
  /// Devuelve `false` si algún producto ya no está disponible en la sucursal;
  /// la pantalla bloquea el guardado para no perder líneas silenciosamente.
  bool prefill({
    required PurchaseEntryInDb entry,
    required List<ProductInDbInBranch> products,
    SupplierInDb? supplier,
  }) {
    _rows.clear();
    _selectedSupplier = supplier;
    _docNumber = entry.docNumber;
    _supplierDocNumber = entry.supplierDocNumber;
    _docDate = DateTime.fromMillisecondsSinceEpoch(entry.docDate);
    _paymentType = entry.paymentType;
    _useKardex = entry.useKardex;
    _registerAsExpense = entry.registerAsExpense;
    _invoiceDiscountPercent = policy.allowsInvoiceDiscount
        ? entry.invoiceDiscountPercent.clamp(0, 100).toDouble()
        : 0;
    _additionalDiscountPercent = policy.allowsAdditionalDiscount
        ? entry.additionalDiscountPercent.clamp(0, 100).toDouble()
        : 0;
    _observations = entry.observations;
    _sessionId++;

    final productsById = {for (final product in products) product.id: product};
    var allProductsFound = true;

    for (final item in entry.items) {
      final product = productsById[item.productId];
      if (product == null) {
        allProductsFound = false;
        continue;
      }
      _rows.add(
        PurchaseProductResult.fromPersisted(
          product: product,
          item: item,
          settings: settings,
          invoiceDiscountPercent: _invoiceDiscountPercent,
          additionalDiscountPercent: _additionalDiscountPercent,
          taxName: taxName,
          taxRate: taxRate,
        ),
      );
    }

    notifyListeners();
    return allProductsFound;
  }

  List<CreatePurchaseEntryItem> _buildItems() {
    return _rows.map((row) => row.toCreateItem()).toList(growable: false);
  }

  CreatePurchaseEntry? generateCreate() {
    if (!canSave) return null;
    return CreatePurchaseEntry(
      supplierId: _selectedSupplier!.id,
      supplierDocNumber: _supplierDocNumber.trim(),
      docDate: _docDate!.millisecondsSinceEpoch,
      paymentType: _paymentType,
      invoiceDiscountPercent: _invoiceDiscountPercent,
      additionalDiscountPercent: _additionalDiscountPercent,
      useKardex: _useKardex,
      registerAsExpense: _registerAsExpense,
      observations: _observations.trim(),
      items: _buildItems(),
    );
  }

  UpdatePurchaseEntry? generateUpdate() {
    if (!canSave) return null;
    return UpdatePurchaseEntry(
      supplierId: _selectedSupplier!.id,
      supplierDocNumber: _supplierDocNumber.trim(),
      docDate: _docDate!.millisecondsSinceEpoch,
      paymentType: _paymentType,
      invoiceDiscountPercent: _invoiceDiscountPercent,
      additionalDiscountPercent: _additionalDiscountPercent,
      useKardex: _useKardex,
      registerAsExpense: _registerAsExpense,
      observations: _observations.trim(),
      items: _buildItems(),
    );
  }

  void clear() {
    _selectedSupplier = null;
    _docNumber = null;
    _supplierDocNumber = '';
    _docDate = DateTime.now();
    _paymentType = PurchasePaymentType.credit;
    _useKardex = true;
    _registerAsExpense = false;
    _invoiceDiscountPercent = 0;
    _additionalDiscountPercent = 0;
    _observations = '';
    _rows.clear();
    _sessionId++;
    notifyListeners();
  }
}
