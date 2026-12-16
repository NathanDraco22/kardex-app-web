part of '../product_inventory_catalog_web.dart';

class _ContentSection extends StatelessWidget {
  const _ContentSection({
    required this.showWholesaleUnits,
  });

  final bool showWholesaleUnits;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReadProductInBranchCubit>().state;

    if (state is ReadProductInBranchLoading) {
      return const Column(
        children: [
          LinearProgressIndicator(),
        ],
      );
    }

    if (state is ReadProductInBranchFailure) {
      return Center(child: Text(state.message));
    }

    if (state is! ReadProductInBranchSuccess) {
      return const SizedBox.shrink();
    }

    final products = state.products;

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final maxScrollExtend = notification.metrics.maxScrollExtent;
        final scrollOffset = notification.metrics.pixels;
        final nextPageThreshold = maxScrollExtend * 0.65;

        if (scrollOffset >= nextPageThreshold) {
          context.read<ReadProductInBranchCubit>().getNextPage(getIt<AuthCubit>().currentBranchId);
        }
        return false;
      },
      child: BasicTableListView(
        columns: [
          BasicTableColumn(
            flex: 4,
            label: const Text(
              "Producto",
            ),
          ),

          BasicTableColumn(
            flex: 2,
            label: Column(
              children: [
                const Text(
                  "Existencia",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  "Costo",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.green.shade900,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          BasicTableColumn(
            flex: 2,
            label: const Text(
              "Precio",
              textAlign: TextAlign.center,
            ),
          ),
        ],
        itemCount: products.length,
        rowBuilder: (context, index) {
          Color color = RowColorTool.getRowColor(index);

          final product = products[index];
          final editedIndex = state.editedProducts.indexWhere((p) => p.id == product.id);
          final currentProduct = editedIndex >= 0 ? state.editedProducts[editedIndex] : product;

          if (state.newProducts.any((p) => p.id == product.id)) {
            color = Colors.yellow.shade200;
          } else if (editedIndex >= 0) {
            color = Colors.blue.shade100;
          }

          final averageCost = NumberFormatter.convertToMoneyLike(
            currentProduct.account.averageCost,
          );

          final price = NumberFormatter.convertToMoneyLike(
            currentProduct.saleProfile.salePrice,
          );

          return BasicTableRow(
            color: color,
            onTap: () => _openProductEditor(context, currentProduct),

            cells: [
              BasicTableCell(
                content: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ImageViewerWidget(
                      imageUrls: currentProduct.image.isNotEmpty ? [currentProduct.image] : [],
                      width: 50,
                      height: 50,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            currentProduct.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.qr_code, size: 12),
                              Text(currentProduct.displayCode),
                              if (!currentProduct.tracksInventory) ...[
                                const SizedBox(width: 6),
                                ProductTypeBadge(
                                  productType: currentProduct.productType,
                                  compact: true,
                                ),
                              ],
                              if (currentProduct.isVariantParent) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'Variantes',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Row(
                            children: [
                              Flexible(
                                fit: FlexFit.tight,
                                child: Text(
                                  currentProduct.brandName,
                                  style: const TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                              Flexible(
                                fit: FlexFit.tight,
                                child: Text(
                                  currentProduct.unitName,
                                  style: const TextStyle(
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              BasicTableCell(
                content: currentProduct.isVariantParent
                    ? Text(
                        '—',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade500),
                      )
                    : Column(
                        children: [
                          if (currentProduct.tracksInventory)
                            StockQuantityLabel(
                              baseStock: currentProduct.account.currentStock,
                              baseUnitName: currentProduct.unitName,
                              displayUnitName: currentProduct.defaultUnitName,
                              displayUnitFactor: currentProduct.defaultUnitFactor,
                              color: currentProduct.account.currentStock > 0
                                  ? Colors.green.shade900
                                  : Colors.red.shade900,
                              textAlign: TextAlign.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              showBase: false,
                              showWholesaleBreakdown: showWholesaleUnits,
                              wholesaleUnitName: currentProduct.wholesaleUnitName,
                              wholesaleUnitFactor: currentProduct.wholesaleUnitFactor,
                            )
                          else
                            Text(
                              "Ilimitado",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.teal.shade700,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          const SizedBox(height: 12),

                          Text(
                            averageCost,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.green.shade900,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
              BasicTableCell(
                content: TextButton(
                  style: TextButton.styleFrom(
                    textStyle: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _openProductEditor(context, currentProduct),
                  child: Text(
                    currentProduct.isVariantParent ? 'Editar precios' : price,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openProductEditor(
    BuildContext context,
    ProductInDbInBranch currentProduct,
  ) async {
    final useProductVariants = getIt<AppSettingsCubit>().policy.useProductVariants;
    if (currentProduct.isVariantParent && useProductVariants) {
      final updatedVariants = await showVariantPriceEditor(
        context,
        currentProduct,
      );
      if (updatedVariants != null && context.mounted) {
        final cubit = context.read<ReadProductInBranchCubit>();
        for (final variant in updatedVariants) {
          cubit.markProductAsEdited(variant);
        }
      }
      return;
    }

    final updatedProduct = await showProductInventoryEditor(context, currentProduct);
    if (updatedProduct != null && context.mounted) {
      context.read<ReadProductInBranchCubit>().markProductAsEdited(updatedProduct);
    }
  }
}
