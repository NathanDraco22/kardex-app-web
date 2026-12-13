import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_product_in_branch_state.dart';

class ReadProductInBranchCubit extends Cubit<ReadProductInBranchState> {
  ReadProductInBranchCubit({
    required this.productsRepository,
  }) : super(ReadProductInBranchInitial());

  final ProductsRepository productsRepository;

  ProductQueryParams _params = ProductQueryParams(offset: 0, limit: 50);
  bool isLastPage = false;

  Future<void> getProducts(String branchId, {ProductQueryParams? params}) async {
    emit(ReadProductInBranchLoading());
    _params = params ?? ProductQueryParams(offset: 0, limit: 50, branchId: branchId);
    isLastPage = false;

    try {
      final products = await productsRepository.getAllProductsInBranch(_params, branchId);

      if (products.length < _params.limit) {
        isLastPage = true;
      }

      _params = ProductQueryParams(
        offset: _params.offset + products.length,
        limit: _params.limit,
        branchId: _params.branchId,
        onlyRootProducts: _params.onlyRootProducts,
        includeChildren: _params.includeChildren,
        excludeVariantParents: _params.excludeVariantParents,
      );

      emit(ReadProductInBranchSuccess(products: products, editedProducts: []));
    } catch (e) {
      emit(ReadProductInBranchFailure(message: e.toString()));
    }
  }

  Future<void> getNextPage(String branchId) async {
    if (isLastPage) return;
    final currentState = state;
    if (currentState is! ReadProductInBranchSuccess) return;
    if (currentState is ReadProductInBranchFetchingMore) return;

    emit(
      ReadProductInBranchFetchingMore(
        products: currentState.products,
        editedProducts: currentState.editedProducts,
      ),
    );

    try {
      final products = await productsRepository.getAllProductsInBranch(_params, branchId);

      if (products.length < _params.limit) {
        isLastPage = true;
      }

      _params = ProductQueryParams(
        offset: _params.offset + products.length,
        limit: _params.limit,
        branchId: branchId,
        onlyRootProducts: _params.onlyRootProducts,
        includeChildren: _params.includeChildren,
        excludeVariantParents: _params.excludeVariantParents,
      );

      emit(
        ReadProductInBranchSuccess(
          products: [...currentState.products, ...products],
          editedProducts: currentState.editedProducts,
        ),
      );
    } catch (e) {
      emit(
        ReadProductInBranchErrorPagination(
          message: e.toString(),
          products: currentState.products,
          editedProducts: currentState.editedProducts,
        ),
      );
    }
  }

  void markProductAsEdited(ProductInDbInBranch product) {
    if (state is! ReadProductInBranchSuccess) return;
    final currentState = state as ReadProductInBranchSuccess;

    final currentEdited = List<ProductInDbInBranch>.from(currentState.editedProducts);

    final index = currentEdited.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      currentEdited[index] = product;
    } else {
      currentEdited.add(product);
    }

    emit(
      ReadProductInBranchSuccess(
        products: currentState.products,
        editedProducts: currentEdited,
      ),
    );
  }
}
