import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/search_product_dialog_panel.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';

Future<ProductInDbInBranch?> showSearchProductInBranchDialog(
  BuildContext context, {
  ProductInDbInBranch? product,
  bool useAverageCost = false,
  bool onlyInventory = false,
  bool onlyRootProducts = false,
  bool excludeVariantParents = false,
  bool includeChildren = false,
}) async {
  final res = await showDialog<ProductInDbInBranch?>(
    context: context,
    builder: (context) => SearchProductInBranchDialog(
      product: product,
      useAverageCost: useAverageCost,
      onlyInventory: onlyInventory,
      onlyRootProducts: onlyRootProducts,
      excludeVariantParents: excludeVariantParents,
      includeChildren: includeChildren,
    ),
  );
  return res;
}

class SearchProductInBranchDialog extends StatefulWidget {
  const SearchProductInBranchDialog({
    super.key,
    this.product,
    this.useAverageCost = false,
    this.onlyInventory = false,
    this.onlyRootProducts = false,
    this.excludeVariantParents = false,
    this.includeChildren = false,
  });

  final ProductInDbInBranch? product;
  final bool useAverageCost;
  final bool onlyInventory;
  final bool onlyRootProducts;
  final bool excludeVariantParents;
  final bool includeChildren;

  @override
  State<SearchProductInBranchDialog> createState() => _SearchProductInBranchDialogState();
}

class _SearchProductInBranchDialogState extends State<SearchProductInBranchDialog> {
  late ProductsRepository _productsRepository;

  String title = "Buscar Producto";

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _productsRepository = context.read<ProductsRepository>();

    if (widget.product != null) {
      title = "Cambiar: ${widget.product!.name} ${widget.product!.brandName} ${widget.product!.defaultUnitName}";
    }
  }

  final tableFocus = FocusNode();

  List<ProductInDbInBranch> products = [];

  int cursorPosition = 0;

  bool isSearching = false;

  @override
  Widget build(BuildContext context) {
    return SearchProductDialogPanel(
      showConstraints: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                flex: 2,
                child: Focus(
                  onKeyEvent: (node, event) {
                    if (event is KeyDownEvent) {
                      if (event.logicalKey == LogicalKeyboardKey.enter) {
                        if (products.isNotEmpty) {
                          Navigator.pop(context, products[cursorPosition]);
                          return KeyEventResult.handled;
                        }
                        return KeyEventResult.handled;
                      }
                      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                        cursorPosition = (cursorPosition - 1 + products.length) % products.length;
                        setState(() {});
                        return KeyEventResult.handled;
                      }
                      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                        cursorPosition = (cursorPosition + 1) % products.length;
                        setState(() {});
                        return KeyEventResult.handled;
                      }
                    }
                    return KeyEventResult.ignored;
                  },
                  child: SearchFieldDebounced(
                    autoFocus: true,
                    onSearch: (value) async {
                      if (value.isEmpty) {
                        products = [];
                        setState(() {});
                        return;
                      }
                      isSearching = true;
                      setState(() {});
                      final branchId = getIt<AuthCubit>().currentBranchId;
                      products = await _productsRepository.searchProductInBranch(
                        value,
                        branchId,
                        onlyInventory: widget.onlyInventory ? true : null,
                        onlyRootProducts: widget.onlyRootProducts,
                        excludeVariantParents: widget.excludeVariantParents,
                        includeChildren: widget.includeChildren,
                      );
                      if (!mounted) return;
                      isSearching = false;
                      setState(() {});
                    },
                  ),
                ),
              ),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: CloseButton(
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ],
          ),
          const Divider(),
          isSearching ? const LinearProgressIndicator() : const SizedBox(),
          SizedBox(
            height: 320,
            child: Builder(
              builder: (context) {
                if (products.isEmpty) {
                  return const Center(
                    child: NoItemWidget(
                      icon: Icons.search,
                      text: "No se encontraron productos",
                    ),
                  );
                }
                return ResultTable(
                  products: products,
                  cursorPosition: cursorPosition,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ResultTable extends StatefulWidget {
  const ResultTable({
    super.key,
    required this.products,
    this.focus,
    this.cursorPosition = 0,
  });

  final List<ProductInDbInBranch> products;
  final FocusNode? focus;
  final int cursorPosition;

  @override
  State<ResultTable> createState() => _ResultTableState();
}

class _ResultTableState extends State<ResultTable> {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      separatorBuilder: (context, index) {
        return const Divider(
          height: 8.0,
          thickness: 2,
        );
      },
      itemCount: widget.products.length,
      itemBuilder: (context, index) {
        final product = widget.products[index];
        Color? color;

        if (index == widget.cursorPosition) {
          color = Colors.yellow.shade100;
        }

        return ProductInBranchResultRow(
          product: product,
          onTap: () async {
            Navigator.pop(context, product);
          },
          color: color,
        );
      },
    );
  }
}

class ProductInBranchResultRow extends StatelessWidget {
  const ProductInBranchResultRow({
    super.key,
    required this.product,
    this.color,
    this.onTap,
  });

  final ProductInDbInBranch product;
  final Color? color;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    final parentWidget = context.findAncestorWidgetOfExactType<SearchProductInBranchDialog>()!;
    final isVariantParent = product.isVariantParent;
    final displayStock = isVariantParent
        ? ProductVariantPolicy.computeParentTotalStock(product.children)
        : product.account.availableStock;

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

    String valueToDisplay = isVariantParent
        ? 'Por variante'
        : NumberFormatter.convertToMoneyLike(value);

    if (!isVariantParent && parentWidget.useAverageCost == true) {
      valueToDisplay = NumberFormatter.convertFromCentsToDouble(value).toString();
    }

    return SizedBox(
      height: 70,
      child: InkWell(
        hoverColor: Colors.yellow.shade100,
        focusColor: Colors.yellow.shade100,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color),
          child: Row(
            children: [
              const SizedBox(width: 8),
              ImageViewerWidget(
                imageUrls: product.image.isNotEmpty ? [product.image] : [],
                width: 44,
                height: 44,
              ),
              const SizedBox(width: 8),
              Flexible(
                fit: FlexFit.tight,
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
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
                        if (isVariantParent)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.indigo.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.indigo.shade200),
                            ),
                            child: Text(
                              'Variantes (${product.children.length})',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.indigo.shade800,
                              ),
                            ),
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
                    displayStock,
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
    );
  }
}
