part of '../daily_product_sales_screen_web.dart';

class _ContentSection extends StatelessWidget {
  const _ContentSection();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReadDailyProductSalesCubit>().state;

    return Card(
      child: Column(
        children: [
          Builder(
            builder: (context) {
              if (state is ReadDailyProductSalesLoading) {
                return const LinearProgressIndicator();
              }
              return const SizedBox.shrink();
            },
          ),
          Builder(
            builder: (context) {
              if (state is! ReadDailyProductSalesSuccess) {
                return const SizedBox.shrink();
              }

              final products = state.productTotals;
              final hasSearch = context.read<ReadDailyProductSalesCubit>().searchQuery.trim().isNotEmpty;

              if (products.isEmpty) {
                return Expanded(
                  child: Center(
                    child: Text(
                      hasSearch
                          ? "No se encontraron productos que coincidan con la búsqueda"
                          : "No hay ventas de productos para los filtros seleccionados",
                    ),
                  ),
                );
              }

              return Expanded(
                child: BasicTableListView(
                  itemCount: products.length,
                  columns: [
                    BasicTableColumn(
                      label: const Text(
                        "Producto",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      flex: 3,
                    ),
                    BasicTableColumn(
                      label: const Align(
                        alignment: .center,
                        child: Text(
                          "Cant.",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      flex: 1,
                    ),
                    BasicTableColumn(
                      label: const Align(
                        alignment: .center,
                        child: Text(
                          "Importe",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      flex: 2,
                    ),
                  ],
                  rowBuilder: (context, index) {
                    final rowColor = RowColorTool.getRowColor(index);
                    final productSale = products[index];

                    return BasicTableRow(
                      color: rowColor,
                      cells: [
                        BasicTableCell(
                          content: Text(productSale.productName),
                        ),
                        BasicTableCell(
                          content: Align(
                            alignment: .center,
                            child: Text(productSale.totalUnits.toString()),
                          ),
                        ),
                        BasicTableCell(
                          content: Align(
                            alignment: .center,
                            child: Text(
                              NumberFormatter.convertFromCentsToUnitsCurrency(productSale.total),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
