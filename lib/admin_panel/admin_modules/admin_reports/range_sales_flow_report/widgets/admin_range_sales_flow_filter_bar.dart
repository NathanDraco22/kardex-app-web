import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/cubit/read_admin_range_sales_flow_cubit.dart';
import 'package:kardex_app_front/widgets/widgets.dart';

class AdminRangeSalesFlowFilterBar extends StatefulWidget {
  const AdminRangeSalesFlowFilterBar({
    super.key,
    this.isCompact = false,
  });

  final bool isCompact;

  @override
  State<AdminRangeSalesFlowFilterBar> createState() =>
      _AdminRangeSalesFlowFilterBarState();
}

class _AdminRangeSalesFlowFilterBarState
    extends State<AdminRangeSalesFlowFilterBar> {
  void _applyFilter(
    BuildContext context,
    ReadAdminRangeSalesFlowCubit cubit,
  ) {
    if (cubit.startDate != null &&
        cubit.endDate != null &&
        cubit.startDate!.isAfter(cubit.endDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La fecha de inicio no puede ser mayor que la fecha fin.',
          ),
        ),
      );
      return;
    }
    cubit.loadReport();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ReadAdminRangeSalesFlowCubit>();
    final isBusy = cubit.state is ReadAdminRangeSalesFlowLoading;

    if (widget.isCompact) {
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: DatePickerListTile(
                      key: ValueKey(cubit.startDate),
                      defaultDate: cubit.startDate,
                      title: 'Fecha Inicio',
                      isActive: !isBusy,
                      onSelected: (value) {
                        cubit.startDate = value;
                      },
                    ),
                  ),
                  const SizedBox(
                    height: 40,
                    child: VerticalDivider(),
                  ),
                  Expanded(
                    child: DatePickerListTile(
                      key: ValueKey(cubit.endDate),
                      defaultDate: cubit.endDate,
                      title: 'Fecha Fin',
                      isActive: !isBusy,
                      onSelected: (value) {
                        cubit.endDate = value;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              MultiBranchSelectorButton(
                selectedBranches: cubit.selectedBranches,
                enabled: !isBusy,
                onSelectionChanged: (branches) {
                  cubit.setBranches(branches);
                },
              ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PrimaryMenuButton(
                    onPressed:
                        isBusy ? null : () => _applyFilter(context, cubit),
                    label: const Text('Filtrar'),
                    icon: const Icon(Icons.filter_alt_rounded),
                  ),
                  const SizedBox(width: 8),
                  SecondaryMenuButton(
                    onPressed: isBusy
                        ? null
                        : () {
                            cubit.clearFilters();
                            setState(() {});
                          },
                    label: const Text('Limpiar'),
                    icon: const Icon(Icons.clear),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // Toolbar horizontal para Tablet y Desktop
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(Icons.calendar_month_rounded, color: Colors.teal),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: DatePickerListTile(
                key: ValueKey(cubit.startDate),
                defaultDate: cubit.startDate,
                title: 'Fecha Inicio',
                isActive: !isBusy,
                onSelected: (value) {
                  cubit.startDate = value;
                },
              ),
            ),
            const SizedBox(
              height: 36,
              child: VerticalDivider(width: 16),
            ),
            Expanded(
              flex: 3,
              child: DatePickerListTile(
                key: ValueKey(cubit.endDate),
                defaultDate: cubit.endDate,
                title: 'Fecha Fin',
                isActive: !isBusy,
                onSelected: (value) {
                  cubit.endDate = value;
                },
              ),
            ),
            const SizedBox(
              height: 36,
              child: VerticalDivider(width: 16),
            ),
            Expanded(
              flex: 3,
              child: MultiBranchSelectorButton(
                selectedBranches: cubit.selectedBranches,
                enabled: !isBusy,
                onSelectionChanged: (branches) {
                  cubit.setBranches(branches);
                },
              ),
            ),
            const SizedBox(width: 12),
            PrimaryMenuButton(
              onPressed: isBusy ? null : () => _applyFilter(context, cubit),
              label: const Text('Filtrar'),
              icon: const Icon(Icons.filter_alt_rounded, size: 18),
            ),
            const SizedBox(width: 8),
            SecondaryMenuButton(
              tooltip: 'Limpiar Filtros',
              onPressed: isBusy
                  ? null
                  : () {
                      cubit.clearFilters();
                      setState(() {});
                    },
              label: const Text('Limpiar'),
              icon: const Icon(Icons.clear, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
