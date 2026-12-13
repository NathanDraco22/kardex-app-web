import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/cubits/transfers/read_transfers_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/transfer_detail/transfer_detail_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/widget/tranfer_status_badge.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/widget/transfer_direction_badge.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class CurrentTranfersMobileScreen extends StatelessWidget {
  const CurrentTranfersMobileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentBranchId = getIt<AuthCubit>().currentBranchId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transferencias'),
        actions: [
          BlocBuilder<ReadTransfersCubit, ReadTransfersState>(
            builder: (context, state) {
              final isLoading = state is ReadTransfersLoading;
              return IconButton(
                tooltip: 'Actualizar',
                onPressed: isLoading
                    ? null
                    : () => context.read<ReadTransfersCubit>().loadPaginatedTransfers(currentBranchId),
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              );
            },
          ),
        ],
      ),
      floatingActionButton: Visibility(
        visible: MediaQuery.viewInsetsOf(context).bottom == 0.0,
        child: FloatingActionButton.extended(
          onPressed: () => _openCreateTransfer(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nueva Transferencia'),
        ),
      ),
      body: const _MobileBody(),
    );
  }
}

Future<void> _openCreateTransfer(BuildContext context) async {
  await context.pushNamed(RouteNames.createTransfer);
}

class _MobileBody extends StatelessWidget {
  const _MobileBody();

  @override
  Widget build(BuildContext context) {
    final currentBranchId = getIt<AuthCubit>().currentBranchId;

    return BlocBuilder<ReadTransfersCubit, ReadTransfersState>(
      builder: (context, state) {
        final cubit = context.read<ReadTransfersCubit>();

        return RefreshIndicator(
          onRefresh: () => cubit.loadPaginatedTransfers(currentBranchId),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 80),
            children: [
              const _MobileFilters(),
              if (state is ReadTransfersLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              const SizedBox(height: 8),
              if (state is ReadTransfersInitial || state is ReadTransfersLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state is ReadTransfersError)
                AppEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'No se pudieron cargar las transferencias',
                  subtitle: state.message,
                  accentColor: AppThemeTokens.danger,
                  actionLabel: 'Reintentar',
                  actionIcon: Icons.refresh_rounded,
                  onAction: () => cubit.loadPaginatedTransfers(currentBranchId),
                )
              else if (state is ReadTransfersSuccess) ...[
                if (state.transfers.isEmpty)
                  AppEmptyState(
                    icon: Icons.swap_horiz_rounded,
                    title: 'Sin transferencias',
                    subtitle: 'No hay transferencias registradas para los filtros seleccionados.',
                    accentColor: AppThemeTokens.teal,
                    actionLabel: 'Nueva Transferencia',
                    actionIcon: Icons.add_rounded,
                    onAction: () => _openCreateTransfer(context),
                  )
                else ...[
                  Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var index = 0; index < state.transfers.length; index++) ...[
                          _MobileTransferTile(
                            transfer: state.transfers[index],
                            currentBranchId: currentBranchId,
                            backgroundColor: _resolveTileColor(index, state, state.transfers[index].id),
                            onTap: () => showTransferDetailScreen(context, state.transfers[index]),
                          ),
                          if (index < state.transfers.length - 1)
                            const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
                        ],
                      ],
                    ),
                  ),
                  if (state.loadMoreError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Center(
                        child: Text(
                          'Error al cargar más transferencias',
                          style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                        ),
                      ),
                    ),
                  if (!cubit.isLastPage)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Center(
                        child: TextButton.icon(
                          onPressed: state.isLoadingMore
                              ? null
                              : () => cubit.getNextPage(currentBranchId),
                          icon: state.isLoadingMore
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.expand_more_rounded),
                          label: Text(state.isLoadingMore ? 'Cargando...' : 'Cargar más'),
                        ),
                      ),
                    ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Color _resolveTileColor(int index, ReadTransfersSuccess state, String transferId) {
    if (state.updatedTransferIds.contains(transferId)) {
      return Colors.blue.shade100;
    }
    if (state.newTransferIds.contains(transferId)) {
      return Colors.yellow.shade200;
    }
    return RowColorTool.getRowColor(index);
  }
}

class _MobileTransferTile extends StatelessWidget {
  const _MobileTransferTile({
    required this.transfer,
    required this.currentBranchId,
    required this.backgroundColor,
    required this.onTap,
  });

  final TransferInDb transfer;
  final String currentBranchId;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isOutgoing = transfer.origin == currentBranchId;
    final branchName = resolveCounterpartyBranchName(transfer, currentBranchId);
    final date = DateTimeTool.formatddMMyy(
      DateTime.fromMillisecondsSinceEpoch(transfer.createdAt),
    );

    return Material(
      color: backgroundColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TransferDirectionBadge(isOutgoing: isOutgoing, compact: true),
                  TranferStatusBadge(status: transfer.status),
                ],
              ),
              Text(
                branchName,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Doc: ${transfer.docNumber}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileFilters extends StatefulWidget {
  const _MobileFilters();

  @override
  State<_MobileFilters> createState() => _MobileFiltersState();
}

class _MobileFiltersState extends State<_MobileFilters> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ReadTransfersCubit>();
    final branchId = getIt<AuthCubit>().currentBranchId;

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.filter_list_rounded, size: 18, color: Color(0xFF475569)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Filtros',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                    color: const Color(0xFF475569),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  DropdownButtonFormField<TransferFilterType>(
                    key: ValueKey('mobile_dir_${cubit.currentFilterType.name}'),
                    initialValue: cubit.currentFilterType,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    items: TransferFilterType.values
                        .map(
                          (type) => DropdownMenuItem<TransferFilterType>(
                            value: type,
                            child: Text(type.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        cubit.setFilterType(value, branchId);
                      }
                    },
                  ),
                  DropdownButtonFormField<TransferStatus?>(
                    key: ValueKey('mobile_status_${cubit.statusFilter?.name ?? 'all'}'),
                    initialValue: cubit.statusFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Estado',
                      isDense: true,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    items: [
                      const DropdownMenuItem<TransferStatus?>(
                        value: null,
                        child: Text('Todos'),
                      ),
                      ...TransferStatus.values.map(
                        (status) => DropdownMenuItem<TransferStatus?>(
                          value: status,
                          child: Text(status.label),
                        ),
                      ),
                    ],
                    onChanged: (value) => cubit.setStatusFilter(value, branchId),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => cubit.clearFilters(branchId),
                      icon: const Icon(Icons.clear, size: 18),
                      label: const Text('Limpiar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
