import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/commercial/commercial_product_modal.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/widgets/dialogs/product_in_branch_info_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/commercial/search_product_commercial_dialog.dart';
import 'package:kardex_app_front/widgets/variants/variant_quantity_matrix_dialog.dart';

Future<CommercialProductResult?> showCommercialProductSearchDelegate(
  BuildContext context, {
  int defaultPriceLevel = 1,
  String preferredUnitType = 'min',
  bool restrictStock = true,
  bool hasClientPricePreference = false,
}) async {
  final results = await showCommercialProductsSearchDelegate(
    context,
    defaultPriceLevel: defaultPriceLevel,
    preferredUnitType: preferredUnitType,
    restrictStock: restrictStock,
    hasClientPricePreference: hasClientPricePreference,
  );
  if (results == null || results.isEmpty) return null;
  return results.first;
}

Future<List<CommercialProductResult>?> showCommercialProductsSearchDelegate(
  BuildContext context, {
  int defaultPriceLevel = 1,
  String preferredUnitType = 'min',
  bool restrictStock = true,
  bool hasClientPricePreference = false,
}) async {
  return await Navigator.push<List<CommercialProductResult>?>(
    context,
    MaterialPageRoute(
      builder: (context) =>
          CustomProductSearchDelegate<List<CommercialProductResult>>(
        defaultPriceLevel: defaultPriceLevel,
        onSelect: (ctx, product) async {
          final policy = getIt.isRegistered<AppSettingsCubit>()
              ? getIt<AppSettingsCubit>().policy
              : null;
          final useVariants = policy?.useProductVariants ?? false;
          if (product.isVariantParent && useVariants) {
            final selections = await showVariantQuantityMatrixDialog(
              ctx,
              parentProduct: product,
              priceLevel: defaultPriceLevel,
              restrictStock: restrictStock,
              allowNegativeStock: policy?.allowNegativeStock ?? false,
            );
            if (selections == null || selections.isEmpty) return null;
            return buildCommercialResultsFromVariantSelections(selections);
          }

          final single = await showCommercialProductModal(
            ctx,
            product: product,
            defaultPriceLevel: defaultPriceLevel,
            preferredUnitType: preferredUnitType,
            restrictStock: restrictStock,
            hasClientPricePreference: hasClientPricePreference,
          );
          if (single == null) return null;
          return [single];
        },
      ),
    ),
  );
}

Future<void> showProductInfoSearchDelegate(BuildContext context) async {
  return await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (context) => CustomProductSearchDelegate<void>(
        onSelect: (ctx, product) async {
          await showProductInBranchInfoDialog(ctx, product: product);
        },
      ),
    ),
  );
}

class CustomProductSearchDelegate<T> extends StatefulWidget {
  const CustomProductSearchDelegate({
    super.key,
    required this.onSelect,
    this.defaultPriceLevel = 1,
  });

  final Future<T?> Function(BuildContext, ProductInDbInBranch) onSelect;
  final int defaultPriceLevel;

  @override
  State<CustomProductSearchDelegate<T>> createState() => _CustomProductSearchDelegateState<T>();
}

class _CustomProductSearchDelegateState<T> extends State<CustomProductSearchDelegate<T>> {
  bool isSearching = false;

  List<ProductInDbInBranch> products = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text("Buscar Producto"),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Column(
            children: [
              Row(
                children: [
                  Flexible(
                    child: SearchFieldDebounced(
                      autoFocus: true,
                      onSearch: (value) async {
                        if (value.isEmpty) return;
                        isSearching = true;
                        setState(() {});
                        final branchId = getIt<AuthCubit>().currentBranchId;
                        final useVariants =
                            getIt.isRegistered<AppSettingsCubit>() &&
                            getIt<AppSettingsCubit>().policy.useProductVariants;
                        products = await context
                            .read<ProductsRepository>()
                            .searchProductInBranch(
                              value,
                              branchId,
                              onlyRootProducts: useVariants,
                              includeChildren: useVariants,
                              excludeVariantParents: !useVariants,
                            );
                        if (!mounted) return;
                        isSearching = false;
                        setState(() {});
                      },
                    ),
                  ),
                ],
              ),
              if (isSearching) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),

      body: ListView.separated(
        separatorBuilder: (context, index) => const Divider(
          height: 0.0,
          thickness: 1.0,
        ),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];

          return _ProductInBranchResultRow(
            product: product,
            defaultPriceLevel: widget.defaultPriceLevel,
            color: Colors.white,
            onTap: () async {
              final res = await widget.onSelect(context, product);
              if (res == null) return;
              if (!context.mounted) return;
              Navigator.pop(context, res);
            },
          );
        },
      ),
    );
  }
}

class _ProductInBranchResultRow extends StatelessWidget {
  const _ProductInBranchResultRow({
    required this.product,
    this.defaultPriceLevel = 1,
    this.color,
    this.onTap,
  });

  final ProductInDbInBranch product;
  final int defaultPriceLevel;
  final Color? color;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final activeChildren = product.isVariantParent
        ? product.children
            .where((v) => v.isActive && !v.isDeleted)
            .toList(growable: false)
        : const <ProductInDbInBranch>[];

    final String valueToDisplay;
    if (product.isVariantParent) {
      final range = ProductVariantPolicy.computeParentPriceRange(
        activeChildren,
        priceLevel: defaultPriceLevel,
      );
      valueToDisplay = range == null
          ? '-'
          : range.isSinglePrice
              ? NumberFormatter.convertToMoneyLike(range.minPrice)
              : '${NumberFormatter.convertToMoneyLike(range.minPrice)} – ${NumberFormatter.convertToMoneyLike(range.maxPrice)}';
    } else {
      final value = UnitConversionTool.toDisplayPriceOrCost(
        product.saleProfile.salePrice,
        product.defaultUnitFactor,
        priceUnitFactor: product.priceUnitFactor,
      );
      valueToDisplay = NumberFormatter.convertToMoneyLike(value);
    }

    return SizedBox(
      height: 110,
      child: InkWell(
        hoverColor: Colors.yellow.shade100,
        focusColor: Colors.yellow.shade100,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                ImageViewerWidget(
                  imageUrls: product.image.isNotEmpty ? [product.image] : [],
                  width: 50,
                  height: 50,
                ),
                const SizedBox(width: 8),
                Flexible(
                  fit: FlexFit.tight,
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DisplayProductCode(product: product),
                      Row(
                        children: [
                          Flexible(
                            fit: FlexFit.tight,
                            child: Text(product.brandName),
                          ),

                          Flexible(
                            fit: FlexFit.tight,
                            child: Text(product.defaultUnitName),
                          ),
                        ],
                      ),

                      const Divider(height: 4),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            fit: FlexFit.tight,
                            child: Text(
                              valueToDisplay,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.green,
                              ),
                            ),
                          ),
                          Flexible(
                            fit: FlexFit.tight,
                            child: product.isVariantParent
                                ? Builder(
                                    builder: (context) {
                                      final totalStock =
                                          ProductVariantPolicy.computeParentTotalStock(
                                            activeChildren,
                                          );
                                      return Row(
                                        children: [
                                          Text(
                                            '$totalStock',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: totalStock <= 0
                                                  ? Colors.red
                                                  : Colors.blue,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${activeChildren.length} var.',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  )
                                : !product.tracksInventory
                                ? Align(
                                    alignment: Alignment.centerLeft,
                                    child: ProductTypeBadge(
                                      productType: product.productType,
                                      compact: true,
                                    ),
                                  )
                                : Builder(
                                    builder: (context) {
                                      Color color = Colors.blue;

                                      if (product.account.availableStock <= 0) {
                                        color = Colors.red;
                                      }
                                      return Text(
                                        NumberFormatter.formatDisplayStock(
                                          product.account.availableStock,
                                          product.defaultUnitFactor,
                                          selectedUnitName: product.defaultUnitName,
                                          standardUnitName: product.defaultUnitName,
                                          standardUnitFactor: product.defaultUnitFactor,
                                        ),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: color,
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Flexible(
                //   fit: FlexFit.tight,
                //   child: Column(
                //     children: [
                //       Text(
                //         product.account.availableStock.toString(),
                //         style: const TextStyle(
                //           fontSize: 15,
                //           fontWeight: FontWeight.w600,
                //           color: Colors.blue,
                //         ),
                //       ),
                //       Text(
                //         valueToDisplay,
                //         style: const TextStyle(
                //           fontSize: 15,
                //           fontWeight: FontWeight.w600,
                //           color: Colors.green,
                //         ),
                //       ),
                //     ],
                //   ),
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
