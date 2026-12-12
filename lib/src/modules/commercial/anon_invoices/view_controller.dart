import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/modules/commercial/shared/invoice_totals_recalculator.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';

class AnonInvoiceViewController extends ChangeNotifier with InvoiceTotalsRecalculator {
  DateTime? _selectedDate;
  String description = '';
  List<CommercialProductResult> items = [];

  @override
  List<CommercialProductResult> get invoiceItems => items;

  @override
  bool get invoiceRoundingEnabled => InvoiceRounding.isEnabled;

  DateTime get selectedDate => _selectedDate ?? DateTime.now();
  set selectedDate(DateTime value) {
    _selectedDate = value;
    notifyListeners();
  }

  int get totalItems => items.length;

  @override
  DiscountType? invoiceDiscountType;
  @override
  int invoiceDiscountValue = 0;

  void setInvoiceDiscount(DiscountType? type, int value) {
    if (type == null || value <= 0) {
      invoiceDiscountType = null;
      invoiceDiscountValue = 0;
    } else {
      invoiceDiscountType = type;
      invoiceDiscountValue = type == DiscountType.percentage ? value.clamp(0, 100) : value.clamp(0, itemsNetTotal);
    }
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void clearInvoiceDiscount() {
    if (invoiceDiscountType == null && invoiceDiscountValue == 0) return;
    invoiceDiscountType = null;
    invoiceDiscountValue = 0;
    recalculateInvoiceTotals();
    notifyListeners();
  }

  String? validateTracking(
    CommercialProductResult item, {
    CommercialProductResult? ignore,
  }) {
    final uid = item.uniqueId.trim();
    if (uid.isEmpty) return null;

    if (item.baseQuantity != 1 || item.selectedUnitIndex != 0 || item.conversionFactor != 1) {
      return 'Con UID, la cantidad debe ser 1 unidad base, sin bonificación y en la unidad base.';
    }

    final duplicated = items.any(
      (i) => i != ignore && i.uniqueId.trim() == uid,
    );
    if (duplicated) {
      return 'El UID "$uid" ya está agregado en este documento.';
    }

    return null;
  }

  void addItem(CommercialProductResult item) {
    final uid = item.uniqueId.trim();
    final existingItem = items.any((i) {
      if (i.product.id != item.product.id) return false;
      if (uid.isEmpty) return i.uniqueId.trim().isEmpty;
      return i.uniqueId.trim() == uid;
    });
    if (existingItem) return;

    item.roundUpLineTotals = true;
    items = [...items, item];
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void addItemIfNotExists(CommercialProductResult item) => addItem(item);

  void updateItem(CommercialProductResult oldItem, CommercialProductResult newItem) {
    final index = items.indexOf(oldItem);
    if (index != -1) {
      newItem.roundUpLineTotals = true;
      items[index] = newItem;
      recalculateInvoiceTotals();
      notifyListeners();
    }
  }

  void removeItem(CommercialProductResult item) {
    items.remove(item);
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void refresh() {
    recalculateInvoiceTotals();
    notifyListeners();
  }

  void clear() {
    description = '';
    items = [];
    invoiceDiscountType = null;
    invoiceDiscountValue = 0;
    _selectedDate = null;
    resetInvoiceTotals();
    notifyListeners();
  }

  List<SaleItem> createSaleItemFromCommercial() {
    recalculateInvoiceTotals();
    final saleItems = items.map((commercial) {
      final product = commercial.product;
      return SaleItem(
        product: ProductItem.fromJson({
          ...product.toJson(),
          'unitName': commercial.selectedUnitName.isNotEmpty ? commercial.selectedUnitName : product.unitName,
        }),
        selectedPrice: commercial.selectedPriceLevel,
        cost: product.account.averageCost,
        price: commercial.newPrice,
        quantity: commercial.baseQuantity,
        discountType: commercial.effectiveDiscountType,
        discountPercentage: commercial.discountPercent,
        totalDiscount: commercial.totalDiscount,
        subTotal: commercial.subTotal,
        total: commercial.total,
        conversionFactor: commercial.conversionFactor,
        priceUnitFactor: product.priceUnitFactor,
        selectedUnitName: commercial.selectedUnitName.isNotEmpty ? commercial.selectedUnitName : product.unitName,
        standardUnitName: product.defaultUnitName,
        standardUnitFactor: product.defaultUnitFactor,
        expirationDate: commercial.expirationDate,
        batchCode: commercial.batchCode,
        uniqueId: commercial.uniqueId,
        taxCategory: product.taxCategory.toSaleTaxCategory(),
        taxRate: product.customTaxRate ?? 0.0,
      );
    }).toList();

    return saleItems;
  }
}
