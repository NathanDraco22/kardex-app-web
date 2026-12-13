import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_terminal_product_state.dart';

class ReadTerminalProductCubit extends Cubit<ReadTerminalProductState> {
  ReadTerminalProductCubit({
    required this.productsRepository,
    required this.branchId,
    bool Function()? useProductVariantsProvider,
  })  : _useProductVariantsProvider =
            useProductVariantsProvider ?? _defaultUseProductVariants,
        super(ReadTerminalProductInitial());

  final ProductsRepository productsRepository;
  final String branchId;
  final bool Function() _useProductVariantsProvider;

  static bool _defaultUseProductVariants() =>
      getIt.isRegistered<AppSettingsCubit>()
          ? getIt<AppSettingsCubit>().policy.useProductVariants
          : false;

  bool isLastPage = false;
  bool _isSearchMode = false;
  bool _isLoadingNextPage = false;
  int _searchGeneration = 0;

  List<ProductInDbInBranch> _productsCache = [];

  Future<void> loadProducts() async {
    _searchGeneration++;
    _isSearchMode = false;
    emit(ReadTerminalProductLoading());
    try {
      final useProductVariants = _useProductVariantsProvider();
      final products = await productsRepository.getAllProductsInBranch(
        ProductQueryParams(
          offset: 0,
          limit: paginationItems,
          onlyRootProducts: useProductVariants,
          includeChildren: useProductVariants,
        ),
        branchId,
      );
      if (isClosed) return;
      _productsCache = products;
      isLastPage = products.length < paginationItems;
      emit(ReadTerminalProductSuccess(_productsCache));
    } catch (error) {
      if (isClosed) return;
      emit(ReadTerminalProductError(error.toString()));
    }
  }

  Future<void> getNextPagedProducts() async {
    if (isLastPage || _isSearchMode || _isLoadingNextPage) return;
    _isLoadingNextPage = true;
    try {
      final useProductVariants = _useProductVariantsProvider();
      final products = await productsRepository.getAllProductsInBranch(
        ProductQueryParams(
          offset: _productsCache.length,
          limit: paginationItems,
          onlyRootProducts: useProductVariants,
          includeChildren: useProductVariants,
        ),
        branchId,
      );
      if (isClosed) return;
      if (products.length < paginationItems) isLastPage = true;
      _productsCache = [..._productsCache, ...products];
      if (_isSearchMode) return;
      emit(ReadTerminalProductSuccess(_productsCache));
    } catch (error) {
      log(error.toString());
    } finally {
      _isLoadingNextPage = false;
    }
  }

  Future<List<ProductInDbInBranch>> searchProducts(String keyword) async {
    final generation = ++_searchGeneration;
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      _isSearchMode = false;
      emit(ReadTerminalProductSuccess(_productsCache));
      return _productsCache;
    }

    if (state is ReadTerminalProductSuccess) {
      emit(ReadTerminalProductSearching((state as ReadTerminalProductSuccess).products));
    }

    _isSearchMode = true;
    try {
      final useProductVariants = _useProductVariantsProvider();
      final results = await productsRepository.searchProductInBranch(
        trimmed,
        branchId,
        onlyRootProducts: useProductVariants,
        includeChildren: useProductVariants,
      );
      if (isClosed || generation != _searchGeneration) return [];
      emit(ReadTerminalProductSuccess(results));
      return results;
    } catch (error) {
      if (isClosed || generation != _searchGeneration) return [];
      emit(ReadTerminalProductError(error.toString()));
      return [];
    }
  }
}
