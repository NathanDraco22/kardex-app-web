import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/display_product_code.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/widgets/search_product_dialog_panel.dart';

Future<ProductInDb?> showSearchProductDialog(
  BuildContext context, {
  ProductInDb? product,
  bool onlyInventory = false,
}) async {
  final res = await showDialog<ProductInDb?>(
    context: context,
    builder: (context) => SearchProductDialog(
      product: product,
      onlyInventory: onlyInventory,
    ),
  );
  return res;
}

class SearchProductDialog extends StatefulWidget {
  const SearchProductDialog({
    super.key,
    this.product,
    this.onlyInventory = false,
  });

  final ProductInDb? product;
  final bool onlyInventory;

  @override
  State<SearchProductDialog> createState() => _SearchProductDialogState();
}

class _SearchProductDialogState extends State<SearchProductDialog> {
  late ProductsRepository _productsRepository;

  String title = "Buscar producto";

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _productsRepository = context.read<ProductsRepository>();

    if (widget.product != null) {
      title = "Cambiar: ${widget.product!.name} ${widget.product!.brandName} ${widget.product!.defaultUnitName}";
    }
  }

  final tableFocus = FocusNode();

  List<ProductInDb> products = [];

  int cursorPosition = 0;

  bool isSearching = false;

  @override
  Widget build(BuildContext context) {
    return SearchProductDialogPanel(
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
                child: Focus(
                  onKeyEvent: (node, event) {
                    if (event is KeyDownEvent) {
                      if (event.logicalKey == LogicalKeyboardKey.enter) {
                        if (products.isNotEmpty) {
                          Navigator.pop(context, products[cursorPosition]);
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
                    enableBarcodeScanner: true,
                    onSearch: (value) async {
                      if (value.isEmpty) {
                        products = [];
                        setState(() {});
                        return;
                      }
                      isSearching = true;
                      setState(() {});
                      String? activeBranchId;
                      if (getIt.isRegistered<AuthCubit>()) {
                        final authState = getIt<AuthCubit>().state;
                        if (authState is Authenticated) activeBranchId = authState.branch.id;
                      }
                      products = await _productsRepository.searchProductByKeyword(
                        value,
                        branchId: activeBranchId,
                        onlyInventory: widget.onlyInventory ? true : null,
                      );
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
            height: 300,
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

  final List<ProductInDb> products;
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

        return ProductResultRow(
          product: product,
          onTap: () {
            Navigator.pop(context, product);
          },
          color: color,
        );
      },
    );
  }
}

class ProductResultRow extends StatelessWidget {
  const ProductResultRow({
    super.key,
    required this.product,
    this.color,
    this.onTap,
  });

  final ProductInDb product;
  final Color? color;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: InkWell(
        hoverColor: Colors.yellow.shade100,
        focusColor: Colors.yellow.shade100,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color),
          child: Row(
            crossAxisAlignment: .center,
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
                child: DisplayProductCode(product: product),
              ),
              Flexible(
                fit: FlexFit.tight,
                child: Text(product.brandName),
              ),

              Flexible(
                fit: FlexFit.tight,
                child: Text(product.defaultUnitName),
              ),
              Flexible(
                fit: FlexFit.tight,
                child: Center(
                  child: Builder(
                    builder: (context) {
                      if (product.isActive) {
                        return const StatusTagLabel(
                          label: "Activo",
                          isActive: true,
                        );
                      } else {
                        return const StatusTagLabel(
                          label: "Inactivo",
                          isActive: false,
                        );
                      }
                    },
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
