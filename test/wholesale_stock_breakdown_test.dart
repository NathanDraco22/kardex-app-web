import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/inventory/current_inventory/cubit/read_current_inventory_cubit.dart';
import 'package:kardex_business/kardex_business.dart';

class _FakeInventoriesRepository extends Fake implements InventoriesRepository {
  _FakeInventoriesRepository(this.items);

  final List<InventoryInDb> items;

  @override
  Future<List<InventoryInDb>> getAllInventories(String branchId) async => items;
}

void main() {
  group('UnitDisplayFormatter.formatWholesaleBreakdown', () {
    test('desglosa cajas y unidades sueltas en formato pack', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 235,
        baseUnitName: 'Tableta',
        wholesaleUnitName: 'Caja x100',
        wholesaleUnitFactor: 100,
      );

      expect(result.hasBreakdown, isTrue);
      expect(result.wholesaleQuantity, 2);
      expect(result.primaryText, '2 Caja x100 + 35 Tableta');
      expect(result.totalBaseText, 'Total: 235 Tableta');
    });

    test('omite sufijo redundante (100 U) en el nombre de la unidad mayorista', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 235,
        baseUnitName: 'Tableta',
        wholesaleUnitName: 'Caja x100 (100 U)',
        wholesaleUnitFactor: 100,
      );

      expect(result.hasBreakdown, isTrue);
      expect(result.primaryText, '2 Caja x100 + 35 Tableta');
      expect(result.totalBaseText, 'Total: 235 Tableta');
    });

    test('muestra solo cajas cuando el residuo es cero', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 200,
        baseUnitName: 'Tableta',
        wholesaleUnitName: 'Caja x100',
        wholesaleUnitFactor: 100,
      );

      expect(result.hasBreakdown, isTrue);
      expect(result.primaryText, '2 Caja x100');
      expect(result.totalBaseText, 'Total: 200 Tableta');
    });

    test('muestra solo unidades sueltas cuando es menor a una caja', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 35,
        baseUnitName: 'Tableta',
        wholesaleUnitName: 'Caja x100',
        wholesaleUnitFactor: 100,
      );

      expect(result.hasBreakdown, isTrue);
      expect(result.primaryText, '35 Tableta');
      expect(result.totalBaseText, isNull);
    });

    test('muestra cero unidades cuando el stock es cero', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 0,
        baseUnitName: 'Tableta',
        wholesaleUnitName: 'Caja x100',
        wholesaleUnitFactor: 100,
      );

      expect(result.hasBreakdown, isTrue);
      expect(result.primaryText, '0 Tableta');
      expect(result.totalBaseText, isNull);
    });

    test('maneja stock negativo de forma inequívoca', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: -135,
        baseUnitName: 'Tableta',
        wholesaleUnitName: 'Caja x100',
        wholesaleUnitFactor: 100,
      );

      expect(result.hasBreakdown, isTrue);
      expect(result.primaryText, '-1 Caja x100 - 35 Tableta');
      expect(result.totalBaseText, 'Total: -135 Tableta');
    });

    test('desactiva desglose cuando no hay unidad mayorista mayor a 1', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 50,
        baseUnitName: 'Tableta',
        wholesaleUnitName: 'Tableta',
        wholesaleUnitFactor: 1,
      );

      expect(result.hasBreakdown, isFalse);
      expect(result.primaryText, '50 Tableta');
      expect(result.totalBaseText, isNull);
    });

    test('desactiva desglose cuando nombres coinciden ignorando mayúsculas', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 50,
        baseUnitName: 'Unidad',
        wholesaleUnitName: 'unidad',
        wholesaleUnitFactor: 10,
      );

      expect(result.hasBreakdown, isFalse);
    });

    test('usa unidad estandar intermedia para el residuo en escalas continuas', () {
      final result = UnitDisplayFormatter.formatWholesaleBreakdown(
        baseQuantity: 406,
        baseUnitName: '1/4 Libra',
        wholesaleUnitName: 'Quintal',
        wholesaleUnitFactor: 400,
        standardUnitName: 'Libra',
        standardUnitFactor: 4,
      );

      expect(result.hasBreakdown, isTrue);
      expect(result.primaryText, '1 Quintal + 1.5 Libra');
      expect(result.totalBaseText, 'Total: 406 1/4 Libra');
    });
  });

  group('InventoryProduct y BaseProduct wholesaleUnit getters', () {
    test('usa wholesaleUnitIndex cuando es > 0', () {
      final product = InventoryProduct(
        id: 'p1',
        name: 'Paracetamol',
        unitName: 'Tableta',
        tags: const [],
        extraUnits: const [
          ExtraUnit(name: 'Blister x10', conversionFactor: 10),
          ExtraUnit(name: 'Caja x100', conversionFactor: 100),
        ],
        defaultUnitIndex: 1,
        wholesaleUnitIndex: 2,
      );

      expect(product.wholesaleUnitName, 'Caja x100');
      expect(product.wholesaleUnitFactor, 100);
    });

    test('hace fallback a defaultUnit cuando wholesaleUnitIndex es 0 en pack', () {
      final product = InventoryProduct(
        id: 'p2',
        name: 'Ibuprofeno',
        unitName: 'Tableta',
        tags: const [],
        extraUnits: const [
          ExtraUnit(name: 'Caja x100', conversionFactor: 100),
        ],
        defaultUnitIndex: 1,
        wholesaleUnitIndex: 0,
      );

      expect(product.wholesaleUnitName, 'Caja x100');
      expect(product.wholesaleUnitFactor, 100);
    });

    test('no hace fallback a defaultUnit en escala continua sin unidad superior', () {
      final product = InventoryProduct(
        id: 'p_cont',
        name: 'Arroz',
        unitName: '1/4 Libra',
        tags: const [],
        extraUnits: const [
          ExtraUnit(name: 'Libra', conversionFactor: 4),
        ],
        defaultUnitIndex: 1,
        wholesaleUnitIndex: 0,
        priceUnitFactor: 4,
      );

      expect(product.wholesaleUnitName, '1/4 Libra');
      expect(product.wholesaleUnitFactor, 1);
    });

    test('maneja wholesaleUnitIndex fuera de rango o con factor <= 1', () {
      final outOfRange = InventoryProduct(
        id: 'p_oor',
        name: 'Producto',
        unitName: 'Tableta',
        tags: const [],
        extraUnits: const [
          ExtraUnit(name: 'Caja x10', conversionFactor: 10),
        ],
        defaultUnitIndex: 1,
        wholesaleUnitIndex: 99,
      );
      expect(outOfRange.wholesaleUnitName, 'Caja x10');
      expect(outOfRange.wholesaleUnitFactor, 10);

      final invalidFactor = BaseProduct(
        name: 'Base',
        unitName: 'Tableta',
        categoryName: 'Med',
        tags: const [],
        hasIva: false,
        extraUnits: const [
          ExtraUnit(name: 'Unit1', conversionFactor: 1),
        ],
        wholesaleUnitIndex: 1,
      );
      expect(invalidFactor.wholesaleUnitName, 'Tableta');
      expect(invalidFactor.wholesaleUnitFactor, 1);
    });
  });

  group('ReadCurrentInventoryCubit', () {
    test('toggleWholesaleUnits y búsqueda por nombre/código preservan estado', () async {
      final now = DateTime(2026, 12, 16);
      final cubit = ReadCurrentInventoryCubit(
        inventoriesRepository: _FakeInventoriesRepository([
          InventoryInDb(
            branchId: 'b1',
            product: InventoryProduct(
              id: 'p1',
              name: 'Paracetamol 500mg',
              code: 'MED-001',
              unitName: 'Tableta',
              tags: const [],
              extraUnits: const [ExtraUnit(name: 'Caja x100', conversionFactor: 100)],
              wholesaleUnitIndex: 1,
            ),
            currentStock: 235,
            averageCost: 100,
            lastCost: 100,
            createdAt: now,
          ),
          InventoryInDb(
            branchId: 'b1',
            product: InventoryProduct(
              id: 'p2',
              name: 'Alcohol 70%',
              code: 'ALC-002',
              unitName: 'Frasco',
              tags: const [],
            ),
            currentStock: 10,
            averageCost: 500,
            lastCost: 500,
            createdAt: now,
          ),
        ]),
      );

      await cubit.loadAllInventories('b1');
      expect(cubit.state, isA<ReadCurrentInventorySuccess>());
      expect((cubit.state as ReadCurrentInventorySuccess).showWholesaleUnits, isFalse);

      cubit.toggleWholesaleUnits(true);
      expect((cubit.state as ReadCurrentInventorySuccess).showWholesaleUnits, isTrue);

      await cubit.searchInventoryByKeyword('  ALC-002 ');
      final filtered = cubit.state as ReadCurrentInventorySuccess;
      expect(filtered.inventories.length, 1);
      expect(filtered.inventories.first.product.id, 'p2');
      expect(filtered.showWholesaleUnits, isTrue);

      await cubit.close();
    });
  });
}
