part of '../sale_terminal_screen_web.dart';

class _ProductsSection extends StatefulWidget {
  const _ProductsSection();

  @override
  State<_ProductsSection> createState() => _ProductsSectionState();
}

class _ProductsSectionState extends State<_ProductsSection> {
  String? _selectedCategory;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      context.read<ReadTerminalProductCubit>().getNextPagedProducts();
    }
  }

  void _quickAdd(BuildContext context, ProductInDbInBranch product) {
    final viewController = SaleTerminalWebMediator.of(context).viewController;
    if (product.isVariantParent) {
      openVariantMatrixForParent(
        context,
        parentProduct: product,
        viewController: viewController,
      );
      return;
    }
    final result = CommercialProductResult(
      product: product,
      defaultPriceLevel: viewController.selectedPriceLevel,
      preferredUnitType: viewController.isWholesale ? 'max' : 'min',
    );
    result.quantity = 1;
    if (result.baseQuantity <= 0) {
      DialogManager.showInfoDialog(context, "La cantidad debe ser mayor a 0");
      viewController.requestSearchFocus();
      return;
    }
    if (product.tracksInventory && result.baseQuantity > product.account.availableStock) {
      DialogManager.showInfoDialog(context, "No hay stock disponible");
      viewController.requestSearchFocus();
      return;
    }
    viewController.quickAddItem(result);
  }

  Future<void> _openProduct(BuildContext context, ProductInDbInBranch product) async {
    final viewController = SaleTerminalWebMediator.of(context).viewController;
    if (product.isVariantParent) {
      await openVariantMatrixForParent(
        context,
        parentProduct: product,
        viewController: viewController,
      );
      return;
    }
    final res = await showCommercialProductDialog(
      context,
      product: product,
      defaultPriceLevel: viewController.selectedPriceLevel,
      preferredUnitType: viewController.isWholesale ? 'max' : 'min',
      hasClientPricePreference: viewController.hasClientPricePreference,
    );
    if (!context.mounted) return;
    if (res == null) {
      viewController.requestSearchFocus();
      return;
    }
    if (res.baseQuantity <= 0) {
      DialogManager.showInfoDialog(context, "La cantidad debe ser mayor a 0");
      viewController.requestSearchFocus();
      return;
    }
    if (res.product.tracksInventory && res.baseQuantity > res.product.account.availableStock) {
      DialogManager.showInfoDialog(context, "No hay stock disponible");
      viewController.requestSearchFocus();
      return;
    }
    viewController.addItem(res);
    viewController.requestSearchFocus();
  }

  @override
  Widget build(BuildContext context) {
    final viewController = SaleTerminalWebMediator.of(context).viewController;

    return Focus(
      canRequestFocus: false,
      descendantsAreFocusable: false,
      child: Card(
        margin: EdgeInsets.zero,
        child: BlocBuilder<ReadTerminalProductCubit, ReadTerminalProductState>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state is ReadTerminalProductLoading || state is ReadTerminalProductSearching)
                  const LinearProgressIndicator(minHeight: 3),
                Expanded(
                  child: _buildContent(context, state, viewController),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ReadTerminalProductState state,
    SaleTerminalViewController viewController,
  ) {
    return switch (state) {
      ReadTerminalProductInitial() || ReadTerminalProductLoading() => const Center(child: CircularProgressIndicator()),
      ReadTerminalProductError(:final message) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            const SizedBox(height: 8),
            PrimaryMenuButton(
              onPressed: () => context.read<ReadTerminalProductCubit>().loadProducts(),
              icon: const Icon(Icons.refresh),
              label: const Text("Reintentar"),
            ),
          ],
        ),
      ),
      ReadTerminalProductSuccess(:final products) => _buildProductGrid(context, products, viewController),
    };
  }

  Widget _buildProductGrid(
    BuildContext context,
    List<ProductInDbInBranch> products,
    SaleTerminalViewController viewController,
  ) {
    final categories = <String>{
      for (final product in products)
        if (product.categoryName != null && product.categoryName!.isNotEmpty) product.categoryName!,
    }.toList()..sort();

    final filtered = _selectedCategory == null
        ? products
        : products.where((p) => p.categoryName == _selectedCategory).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text("Todos"),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                for (final category in categories) ...[
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: Text(category),
                    selected: _selectedCategory == category,
                    onSelected: (_) => setState(() => _selectedCategory = category),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text("No se encontraron productos"))
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = (constraints.maxWidth / 320).floor().clamp(2, 4);
                    return GridView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(8),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        mainAxisExtent: 110,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final product = filtered[index];
                        return TerminalProductTile(
                          product: product,
                          priceLevelListenable: viewController,
                          onTap: () => _quickAdd(context, product),
                          onLongPress: () => _openProduct(context, product),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
