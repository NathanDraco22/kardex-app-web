part of '../current_tranfers_screen_web.dart';

class _ContentSection extends StatelessWidget {
  const _ContentSection();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ReadTransfersCubit>();
    final state = cubit.state;
    final filterType = cubit.currentFilterType;
    final currentBranchId = getIt<AuthCubit>().currentBranchId;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Builder(
        builder: (context) {
          if (state is ReadTransfersLoading || state is ReadTransfersInitial) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state is ReadTransfersError) {
            return AppEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'No se pudieron cargar las transferencias',
              subtitle: state.message,
              accentColor: AppThemeTokens.danger,
              actionLabel: 'Reintentar',
              actionIcon: Icons.refresh_rounded,
              onAction: () => cubit.loadPaginatedTransfers(currentBranchId),
            );
          }

          final successState = state as ReadTransfersSuccess;
          final transfers = successState.transfers;

          if (transfers.isEmpty) {
            return AppEmptyState(
              icon: Icons.swap_horiz_rounded,
              title: 'Sin transferencias',
              subtitle: 'No hay transferencias registradas para los filtros seleccionados.',
              accentColor: AppThemeTokens.teal,
              actionLabel: 'Nueva Transferencia',
              actionIcon: Icons.add_rounded,
              onAction: () => _openCreateTransfer(context),
            );
          }

          final branchColumnTitle = switch (filterType) {
            TransferFilterType.all => 'Sucursal',
            TransferFilterType.sent => 'Destino',
            TransferFilterType.received => 'Origen',
          };

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => cubit.loadPaginatedTransfers(currentBranchId),
                  child: BasicTableListView(
                    itemCount: transfers.length,
                    columns: [
                      BasicTableColumn(
                        label: const Text('Fecha', style: TextStyle(fontWeight: FontWeight.bold)),
                        flex: 1,
                      ),
                      BasicTableColumn(
                        label: const Text('Dirección', style: TextStyle(fontWeight: FontWeight.bold)),
                        flex: 1,
                      ),
                      BasicTableColumn(
                        label: Text(branchColumnTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                        flex: 2,
                      ),
                      BasicTableColumn(
                        label: const Text('Doc', style: TextStyle(fontWeight: FontWeight.bold)),
                        flex: 1,
                      ),
                      BasicTableColumn(
                        label: const Text('Estado', style: TextStyle(fontWeight: FontWeight.bold)),
                        flex: 1,
                      ),
                    ],
                    rowBuilder: (context, index) {
                      final transfer = transfers[index];
                      final date = DateTimeTool.formatddMMyy(
                        DateTime.fromMillisecondsSinceEpoch(transfer.createdAt),
                      );
                      final isOutgoing = transfer.origin == currentBranchId;
                      final branchName = resolveCounterpartyBranchName(transfer, currentBranchId);

                      Color rowColor = RowColorTool.getRowColor(index);
                      if (successState.updatedTransferIds.contains(transfer.id)) {
                        rowColor = Colors.blue.shade100;
                      } else if (successState.newTransferIds.contains(transfer.id)) {
                        rowColor = Colors.yellow.shade200;
                      }

                      return BasicTableRow(
                        color: rowColor,
                        onTap: () => showTransferDetailScreen(context, transfer),
                        cells: [
                          BasicTableCell(content: Text(date)),
                          BasicTableCell(
                            content: Align(
                              alignment: Alignment.centerLeft,
                              child: TransferDirectionBadge(isOutgoing: isOutgoing),
                            ),
                          ),
                          BasicTableCell(content: Text(branchName)),
                          BasicTableCell(content: Text(transfer.docNumber)),
                          BasicTableCell(
                            content: Align(
                              alignment: Alignment.centerLeft,
                              child: TranferStatusBadge(status: transfer.status),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              _TableFooter(
                count: transfers.length,
                isLastPage: cubit.isLastPage,
                isLoadingMore: successState.isLoadingMore,
                loadMoreError: successState.loadMoreError,
                onLoadMore: () => cubit.getNextPage(currentBranchId),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TableFooter extends StatelessWidget {
  const _TableFooter({
    required this.count,
    required this.isLastPage,
    required this.isLoadingMore,
    required this.loadMoreError,
    required this.onLoadMore,
  });

  final int count;
  final bool isLastPage;
  final bool isLoadingMore;
  final String? loadMoreError;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total Transferencias: $count',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Color(0xFF475569),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loadMoreError != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    'Error al cargar más',
                    style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                  ),
                ),
              if (!isLastPage)
                TextButton.icon(
                  onPressed: isLoadingMore ? null : onLoadMore,
                  icon: isLoadingMore
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.expand_more_rounded, size: 18),
                  label: Text(isLoadingMore ? 'Cargando...' : 'Cargar más'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
