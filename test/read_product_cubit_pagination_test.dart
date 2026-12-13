import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_list/cubit/read_product_cubit.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDb _makeProduct(String id, {String name = 'Producto'}) {
  return ProductInDb.fromJson({
    'id': id,
    'name': '$name $id',
    'unitName': 'Unidad',
    'createdAt': 1700000000000,
  });
}

class _FakeUnitsRepository extends UnitsRepository {
  _FakeUnitsRepository() : super(UnitsDataSource.instance);

  @override
  Future<List<UnitInDb>> getAllUnits() async => const [];
}

class _FakeProductsRepository extends ProductsRepository {
  _FakeProductsRepository(this._handler) : super(ProductsDataSource.instance);

  final Future<List<ProductInDb>> Function(
    int offset,
    String? branchId,
    ProductType? productType,
  ) _handler;

  final List<int> requestedOffsets = [];

  @override
  Future<List<ProductInDb>> getPaginatedProducts(
    int offset, {
    String? branchId,
    ProductType? productType,
    bool? onlyInventory,
    bool onlyRootProducts = false,
    bool excludeVariantParents = false,
    String? parentId,
  }) {
    requestedOffsets.add(offset);
    return _handler(offset, branchId, productType);
  }
}

void main() {
  group('ReadProductCubit paginación', () {
    test(
      'llamadas concurrentes a getNextPagedProducts solo disparan una petición',
      () async {
        final page1 = List.generate(
          paginationItems,
          (i) => _makeProduct('p$i'),
        );
        final page2Completer = Completer<List<ProductInDb>>();

        late _FakeProductsRepository repo;
        repo = _FakeProductsRepository((offset, _, _) {
          if (offset == 0) return Future.value(page1);
          return page2Completer.future;
        });

        final cubit = ReadProductCubit(
          productsRepository: repo,
          unitsRepository: _FakeUnitsRepository(),
        );
        addTearDown(cubit.close);

        await cubit.loadPaginatedProducts();
        expect(repo.requestedOffsets, [0]);

        // Simula múltiples notificaciones de scroll seguidas al llegar al 70%+.
        final f1 = cubit.getNextPagedProducts();
        final f2 = cubit.getNextPagedProducts();
        final f3 = cubit.getNextPagedProducts();

        expect(repo.requestedOffsets, [0, paginationItems]);

        page2Completer.complete([_makeProduct('p_extra')]);
        await Future.wait([f1, f2, f3]);

        final state = cubit.state as ReadProductSuccess;
        expect(state.products.length, paginationItems + 1);
        expect(state.products.last.id, 'p_extra');
        expect(cubit.isLastPage, isTrue);
      },
    );

    test(
      'deduplica productos por id cuando una página trae elementos ya cargados',
      () async {
        final page1 = List.generate(
          paginationItems,
          (i) => _makeProduct('p$i'),
        );
        final page2 = [
          _makeProduct('p0'),
          _makeProduct('p${paginationItems - 1}'),
          _makeProduct('p_new'),
        ];

        final repo = _FakeProductsRepository((offset, _, _) async {
          if (offset == 0) return page1;
          return page2;
        });

        final cubit = ReadProductCubit(
          productsRepository: repo,
          unitsRepository: _FakeUnitsRepository(),
        );
        addTearDown(cubit.close);

        await cubit.loadPaginatedProducts();
        await cubit.getNextPagedProducts();

        final state = cubit.state as ReadProductSuccess;
        expect(state.products.length, paginationItems + 1);
        expect(
          state.products.map((p) => p.id).toSet().length,
          paginationItems + 1,
        );
      },
    );

    test(
      'setTypeFilter descarta la respuesta de una página en vuelo anterior',
      () async {
        final page1 = List.generate(
          paginationItems,
          (i) => _makeProduct('p$i'),
        );
        final stalePage2Completer = Completer<List<ProductInDb>>();

        final repo = _FakeProductsRepository((offset, _, productType) {
          if (productType == ProductType.service) {
            return Future.value([_makeProduct('srv1', name: 'Servicio')]);
          }
          if (offset == 0) return Future.value(page1);
          return stalePage2Completer.future;
        });

        final cubit = ReadProductCubit(
          productsRepository: repo,
          unitsRepository: _FakeUnitsRepository(),
        );
        addTearDown(cubit.close);

        await cubit.loadPaginatedProducts();
        final staleFuture = cubit.getNextPagedProducts();

        await cubit.setTypeFilter(ProductType.service);
        stalePage2Completer.complete([_makeProduct('stale')]);
        await staleFuture;

        final state = cubit.state as ReadProductSuccess;
        expect(state.products.map((p) => p.id).toList(), ['srv1']);
      },
    );
  });
}
