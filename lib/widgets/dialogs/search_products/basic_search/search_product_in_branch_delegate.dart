import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';

Future<ProductInDbInBranch?> showSearchProductInBranchDelegate(
  BuildContext context,
  bool useAverageCost, {
  bool onlyInventory = false,
  bool onlyRootProducts = false,
  bool includeChildren = false,
}) async {
  return await Navigator.push<ProductInDbInBranch?>(
    context,
    MaterialPageRoute(
      builder: (context) => CustomProductSearchDelegate(
        useAverageCost: useAverageCost,
        onlyInventory: onlyInventory,
        onlyRootProducts: onlyRootProducts,
        includeChildren: includeChildren,
      ),
    ),
  );
}

class CustomProductSearchDelegate extends StatefulWidget {
  const CustomProductSearchDelegate({
    super.key,
    required this.useAverageCost,
    this.onlyInventory = false,
    this.onlyRootProducts = false,
    this.includeChildren = false,
  });
  final bool useAverageCost;
  final bool onlyInventory;
  final bool onlyRootProducts;
  final bool includeChildren;

  @override
  State<CustomProductSearchDelegate> createState() => _CustomProductSearchDelegateState();
}

class _CustomProductSearchDelegateState extends State<CustomProductSearchDelegate> {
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
                        products = await context.read<ProductsRepository>().searchProductInBranch(
                              value,
                              branchId,
                              onlyInventory: widget.onlyInventory ? true : null,
                              onlyRootProducts: widget.onlyRootProducts,
                              includeChildren: widget.includeChildren,
                            );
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
            color: Colors.white,
            onTap: () async {
              Navigator.pop(context, product);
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
    this.color,
    this.onTap,
  });

  final ProductInDbInBranch product;
  final Color? color;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final parentWidget = context.findAncestorWidgetOfExactType<CustomProductSearchDelegate>()!;
    int value = UnitConversionTool.toDisplayPriceOrCost(
      product.saleProfile.salePrice,
      product.defaultUnitFactor,
      priceUnitFactor: product.priceUnitFactor,
    );

    if (parentWidget.useAverageCost == true) {
      value = UnitConversionTool.toDisplayPriceOrCost(
        product.account.averageCost,
        product.defaultUnitFactor,
        priceUnitFactor: product.priceUnitFactor,
      );
    }

    String valueToDisplay = NumberFormatter.convertToMoneyLike(value);

    if (parentWidget.useAverageCost == true) {
      valueToDisplay = NumberFormatter.convertFromCentsToDouble(value).toString();
    }

    return SizedBox(
      height: 105,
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
                    mainAxisAlignment: .center,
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
                    ],
                  ),
                ),

                Flexible(
                  fit: FlexFit.tight,
                  child: Text(
                    NumberFormatter.formatDisplayStock(
                      product.account.availableStock,
                      product.defaultUnitFactor,
                      selectedUnitName: product.defaultUnitName,
                      standardUnitName: product.defaultUnitName,
                      standardUnitFactor: product.defaultUnitFactor,
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Flexible(
                  fit: FlexFit.tight,
                  child: Center(
                    child: Text(
                      valueToDisplay,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
