import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/daily_product_sales/cubit/read_daily_product_sales_cubit.dart';
import 'package:kardex_business/kardex_business.dart';

class _FakeInvoicesRepository extends InvoicesRepository {
  _FakeInvoicesRepository()
      : super(InvoicesDataSource(), InvoiceDevolutionsDataSource());

  List<ProductSalesTotal> itemsToReturn = [];

  @override
  Future<List<ProductSalesTotal>> getAllProductSales(InvoiceQueryParams queryParams) async {
    return itemsToReturn;
  }
}

void main() {
  group('ReadDailyProductSalesCubit', () {
    late _FakeInvoicesRepository repo;
    late ReadDailyProductSalesCubit cubit;

    setUp(() {
      repo = _FakeInvoicesRepository();
      repo.itemsToReturn = [
        ProductSalesTotal(
          productId: 'p1',
          productName: 'Café Molido 500g',
          totalQuantity: 4,
          totalBonQuantity: 0,
          total: 20000,
        ),
        ProductSalesTotal(
          productId: 'p2',
          productName: 'Azúcar Blanca 1kg',
          totalQuantity: 3,
          totalBonQuantity: 1,
          total: 15000,
        ),
        ProductSalesTotal(
          productId: 'p3',
          productName: 'Café Instantáneo',
          totalQuantity: 2,
          totalBonQuantity: 0,
          total: 10000,
        ),
      ];
      cubit = ReadDailyProductSalesCubit(invoicesRepository: repo);
    });

    tearDown(() async {
      await cubit.close();
    });

    test('filtra en memoria por nombre y recalcula totalAmount', () async {
      await cubit.loadDailyProductSales(branchId: 'branch-1');
      final initialState = cubit.state as ReadDailyProductSalesSuccess;
      expect(initialState.productTotals, hasLength(3));
      expect(initialState.totalAmount, 45000);

      cubit.filterByProductName('  café ');
      final filteredState = cubit.state as ReadDailyProductSalesSuccess;
      expect(filteredState.productTotals, hasLength(2));
      expect(filteredState.productTotals.map((e) => e.productId), ['p1', 'p3']);
      expect(filteredState.totalAmount, 30000);
    });

    test('restaura la lista completa al limpiar el texto de búsqueda', () async {
      await cubit.loadDailyProductSales(branchId: 'branch-1');
      cubit.filterByProductName('azúcar');
      expect((cubit.state as ReadDailyProductSalesSuccess).productTotals, hasLength(1));

      cubit.filterByProductName('');
      final restored = cubit.state as ReadDailyProductSalesSuccess;
      expect(restored.productTotals, hasLength(3));
      expect(restored.totalAmount, 45000);
    });

    test('clearFilters reinicia searchQuery y recarga la lista completa', () async {
      await cubit.loadDailyProductSales(branchId: 'branch-1');
      cubit.filterByProductName('azúcar');
      expect(cubit.searchQuery, 'azúcar');

      cubit.clearFilters('branch-1');
      await Future<void>.delayed(Duration.zero);

      expect(cubit.searchQuery, isEmpty);
      final state = cubit.state as ReadDailyProductSalesSuccess;
      expect(state.productTotals, hasLength(3));
      expect(state.totalAmount, 45000);
    });
  });
}
