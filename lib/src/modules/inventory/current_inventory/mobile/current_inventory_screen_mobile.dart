import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/current_inventory_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf_export_tool.dart';
import 'package:kardex_app_front/widgets/super_widgets/search_debounce.dart';

import '../cubit/read_current_inventory_cubit.dart';
import '../widgets/inventory_mobile_row.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';

class CurrentInventoryScreenMobile extends StatelessWidget {
  const CurrentInventoryScreenMobile({super.key});

  @override
  Widget build(BuildContext context) {
    return const _RootScaffold();
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    final readCubit = context.watch<ReadCurrentInventoryCubit>();
    final state = readCubit.state;

    if (state is ReadCurrentInventoryLoading || state is ReadCurrentInventoryInitial) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (state is ReadCurrentInventoryError) {
      return Scaffold(
        appBar: AppBar(title: const Text("Inventario Actual")),
        body: Center(child: Text(state.message)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Inventario Actual"),
        actions: [
          if (state is ReadCurrentInventorySuccess)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () async {
                final template = CurrentInventoryTemplate(
                  title: "Inventario Actual",
                  branchName: getIt<AuthCubit>().currentBranchName,
                  items: state.inventories,
                  total: state.total,
                  showWholesaleUnits: state.showWholesaleUnits,
                );
                await PdfExportTool.export(
                  template,
                  fileName: "inventario_actual.pdf",
                );
              },
            ),
        ],
      ),
      body: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final readCubit = context.watch<ReadCurrentInventoryCubit>();
    final state = readCubit.state as ReadCurrentInventorySuccess;
    final totalInventory = NumberFormatter.convertToMoneyLike(state.total);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(4.0),
        child: Column(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'Productos: ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                              TextSpan(
                                text: state.inventories.length.toString(),
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'Total: ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                              TextSpan(
                                text: totalInventory,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.green.shade700,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 180, maxWidth: 320),
                          child: SearchFieldDebounced(
                            onSearch: (value) {
                              readCubit.searchInventoryByKeyword(value);
                            },
                          ),
                        ),
                        FilterChip(
                          selected: state.showWholesaleUnits,
                          onSelected: (selected) => readCubit.toggleWholesaleUnits(selected),
                          label: const Text("Mayorista"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: Card(
                child: ListView.builder(
                  itemCount: state.inventories.length,
                  itemBuilder: (context, index) {
                    final inventory = state.inventories[index];
                    final product = inventory.product;
                    final rowColor = RowColorTool.getRowColor(index);
                    final breakdown = state.showWholesaleUnits
                        ? UnitDisplayFormatter.formatWholesaleBreakdown(
                            baseQuantity: inventory.currentStock,
                            baseUnitName: product.unitName,
                            wholesaleUnitName: product.wholesaleUnitName,
                            wholesaleUnitFactor: product.wholesaleUnitFactor,
                            standardUnitName: product.defaultUnitName,
                            standardUnitFactor: product.defaultUnitFactor,
                          )
                        : null;
                    final useBreakdown = breakdown != null && breakdown.hasBreakdown;
                    return InventoryRow(
                      color: rowColor,
                      productName: product.name,
                      code: product.code ?? "--",
                      brandName: product.brandName,
                      unitName: product.defaultUnitName,
                      stock: useBreakdown
                          ? breakdown.primaryText
                          : NumberFormatter.formatDisplayStock(
                              inventory.currentStock,
                              product.defaultUnitFactor,
                              selectedUnitName: product.defaultUnitName,
                              standardUnitName: product.defaultUnitName,
                              standardUnitFactor: product.defaultUnitFactor,
                            ),
                      stockSubtitle: useBreakdown ? breakdown.totalBaseText : null,
                      unitCost: NumberFormatter.convertToMoneyLike(
                        UnitConversionTool.toDisplayPriceOrCost(
                          inventory.averageCost,
                          product.defaultUnitFactor,
                          priceUnitFactor: product.priceUnitFactor,
                        ),
                      ),
                      totalValue: NumberFormatter.convertToMoneyLike(inventory.total),
                      image: product.image,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
