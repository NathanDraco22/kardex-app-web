part of '../current_tranfers_screen_web.dart';

class _HeaderSection extends StatelessWidget {
  const _HeaderSection();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ReadTransfersCubit>();
    final branchId = getIt<AuthCubit>().currentBranchId;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<TransferFilterType>(
                    key: ValueKey('transfer_dir_${cubit.currentFilterType.name}'),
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
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<TransferStatus?>(
                    key: ValueKey('transfer_status_${cubit.statusFilter?.name ?? 'all'}'),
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
                    onChanged: (value) {
                      cubit.setStatusFilter(value, branchId);
                    },
                  ),
                ),
                SecondaryMenuButton(
                  onPressed: () => cubit.clearFilters(branchId),
                  icon: const Icon(Icons.clear),
                  label: const Text('Limpiar'),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: () => _openCreateTransfer(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva Transferencia'),
            ),
          ],
        ),
      ),
    );
  }
}
