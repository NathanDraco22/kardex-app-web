part of '../purchase_entry_list_web_screen.dart';

class _ListContentSection extends StatefulWidget {
  const _ListContentSection();

  @override
  State<_ListContentSection> createState() => _ListContentSectionState();
}

class _ListContentSectionState extends State<_ListContentSection> {
  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (metrics.maxScrollExtent <= 0) return false;
    if (metrics.pixels >= metrics.maxScrollExtent - 220) {
      context.read<ReadPurchaseEntriesCubit>().loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadPurchaseEntriesCubit, ReadPurchaseEntriesState>(
      builder: (context, state) {
        if (state is ReadPurchaseEntriesInitial ||
            state is ReadPurchaseEntriesLoading) {
          return const Card(
            margin: EdgeInsets.zero,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is ReadPurchaseEntriesError) {
          return Card(
            margin: EdgeInsets.zero,
            child: AppEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'No se pudieron cargar las compras',
              subtitle: state.message,
              accentColor: AppThemeTokens.danger,
              actionLabel: 'Reintentar',
              actionIcon: Icons.refresh_rounded,
              onAction: () =>
                  context.read<ReadPurchaseEntriesCubit>().refresh(),
            ),
          );
        }

        final success = state as ReadPurchaseEntriesSuccess;

        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              if (success.isRefreshing || success.isLoadingMore)
                const LinearProgressIndicator(minHeight: 2),
              const PurchaseEntryTableHeader(),
              Expanded(
                child: success.items.isEmpty
                    ? AppEmptyState(
                        icon: Icons.shopping_cart_outlined,
                        title: 'Sin compras para los filtros',
                        subtitle:
                            'Ajusta el rango de fechas o registra una nueva compra.',
                        accentColor: AppThemeTokens.indigo,
                        actionLabel: 'Nueva Compra',
                        actionIcon: Icons.add_rounded,
                        onAction: () =>
                            context.pushNamed(RouteNames.purchaseEntryCreate),
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: _onScroll,
                        child: ListView.builder(
                          itemCount: success.items.length,
                          itemBuilder: (context, index) {
                            final entry = success.items[index];
                            return PurchaseEntryTableRow(
                              entry: entry,
                              showDivider: index < success.items.length - 1,
                              index: index,
                              onTap: () => context.pushNamed(
                                RouteNames.purchaseEntryDetail,
                                pathParameters: {
                                  'purchaseEntryId': entry.id,
                                },
                                extra: entry,
                              ),
                            );
                          },
                        ),
                      ),
              ),
              if (success.hasMore)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: TextButton.icon(
                    onPressed: success.isLoadingMore
                        ? null
                        : () =>
                            context.read<ReadPurchaseEntriesCubit>().loadMore(),
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: Text(
                      success.isLoadingMore
                          ? 'Cargando más...'
                          : 'Cargar más registros',
                    ),
                  ),
                ),
              if (success.loadMoreError != null)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 16,
                        color: AppThemeTokens.danger,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          success.loadMoreError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppThemeTokens.danger,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            context.read<ReadPurchaseEntriesCubit>().loadMore(),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 1),
              _TableFooter(items: success.items),
            ],
          ),
        );
      },
    );
  }
}

class _TableFooter extends StatelessWidget {
  const _TableFooter({required this.items});

  final List<PurchaseEntrySummaryInDb> items;

  @override
  Widget build(BuildContext context) {
    final pageTotal = items.fold<int>(0, (sum, entry) => sum + entry.total);

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: Colors.grey.shade50,
      child: Row(
        children: [
          Text(
            'Compras mostradas: ${items.length}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const Spacer(),
          const Text(
            'Total de la página: ',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          Text(
            NumberFormatter.convertToMoneyLike(pageTotal),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
