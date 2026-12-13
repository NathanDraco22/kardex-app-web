import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/purchase_entry_form_actions.dart';
import 'package:kardex_app_front/widgets/variants/variant_entry_matrix_dialog.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDbInBranch _makeVariant({
  required String id,
  required String name,
  int lastCost = 0,
  int averageCost = 0,
  int salePrice = 15000,
}) {
  final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
  return ProductInDbInBranch(
    id: id,
    name: name,
    code: id.toUpperCase(),
    unitName: 'Unidad',
    categoryName: 'Ropa',
    tags: const [],
    hasIva: true,
    isVariantParent: false,
    parentId: 'parent-1',
    variantAttributes: const {'Talla': 'M', 'Color': 'Azul'},
    createdAt: now,
    account: ProductAccountInDb(
      productId: id,
      branchId: 'b1',
      currentStock: 0,
      promiseStock: 0,
      averageCost: averageCost,
      lastCost: lastCost,
      maximumCost: lastCost > averageCost ? lastCost : averageCost,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id,
      salePrice: salePrice,
      salePrice2: salePrice,
      salePrice3: salePrice,
      salePrice4: salePrice,
      discounts: const [],
      updatedAt: now,
    ),
  );
}

void main() {
  const settings = PurchaseEntrySettings();

  test('usa selection.unitCost cuando > 0 y fallback lastCost/averageCost si <= 0', () {
    final withLastCost = _makeVariant(
      id: 'v1',
      name: 'Camisa Polo M Azul',
      lastCost: 12000,
      averageCost: 10000,
    );
    final rowCustomCost = buildPurchaseProductResultFromVariantSelection(
      selection: VariantEntrySelection(
        product: withLastCost,
        quantity: 6,
        unitCost: 14500,
      ),
      settings: settings,
      invoiceDiscountPercent: 0,
      additionalDiscountPercent: 0,
      taxName: 'IVA',
      taxRate: 0,
    );

    expect(rowCustomCost.product.id, 'v1');
    expect(rowCustomCost.quantity, 6);
    expect(rowCustomCost.displayUnitCostDecimal, 14500);

    final rowFallbackLastCost = buildPurchaseProductResultFromVariantSelection(
      selection: VariantEntrySelection(
        product: withLastCost,
        quantity: 2,
        unitCost: 0,
      ),
      settings: settings,
      invoiceDiscountPercent: 0,
      additionalDiscountPercent: 0,
      taxName: 'IVA',
      taxRate: 0,
    );

    expect(rowFallbackLastCost.displayUnitCostDecimal, 12000);

    final withOnlyAverage = _makeVariant(
      id: 'v2',
      name: 'Camisa Polo L Azul',
      lastCost: 0,
      averageCost: 9500,
    );
    final row2 = buildPurchaseProductResultFromVariantSelection(
      selection: VariantEntrySelection(
        product: withOnlyAverage,
        quantity: 4,
        unitCost: 0,
      ),
      settings: settings,
      invoiceDiscountPercent: 0,
      additionalDiscountPercent: 0,
      taxName: 'IVA',
      taxRate: 0,
    );

    expect(row2.product.id, 'v2');
    expect(row2.quantity, 4);
    expect(row2.displayUnitCostDecimal, 9500);
  });

  test('suma cantidad si la variante ya existía en la entrada por compra', () {
    final variant = _makeVariant(
      id: 'v1',
      name: 'Camisa Polo M Azul',
      lastCost: 12000,
    );
    final existing = buildPurchaseProductResultFromVariantSelection(
      selection: VariantEntrySelection(
        product: variant,
        quantity: 3,
        unitCost: 12000,
      ),
      settings: settings,
      invoiceDiscountPercent: 0,
      additionalDiscountPercent: 0,
      taxName: 'IVA',
      taxRate: 0,
    );

    final updated = buildPurchaseProductResultFromVariantSelection(
      selection: VariantEntrySelection(
        product: variant,
        quantity: 5,
        unitCost: 13500,
      ),
      settings: settings,
      invoiceDiscountPercent: 10,
      additionalDiscountPercent: 0,
      taxName: 'IVA',
      taxRate: 0,
      existing: existing,
    );

    expect(updated.quantity, 8);
    expect(updated.invoiceDiscountPercent, 10);
    expect(updated.displayUnitCostDecimal, 13500);
  });
}
