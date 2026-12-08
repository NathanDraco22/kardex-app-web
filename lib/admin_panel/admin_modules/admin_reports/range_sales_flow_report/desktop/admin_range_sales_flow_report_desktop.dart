import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/cubit/read_admin_range_sales_flow_cubit.dart';
import 'package:kardex_app_front/admin_panel/admin_modules/admin_reports/range_sales_flow_report/widgets/widgets.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/widgets.dart';

class AdminRangeSalesFlowReportDesktop extends StatelessWidget {
  const AdminRangeSalesFlowReportDesktop({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1440),
            child: const AdminRangeSalesFlowFilterBar(isCompact: false),
          ),
        ),
        Expanded(
          child: BlocBuilder<ReadAdminRangeSalesFlowCubit,
              ReadAdminRangeSalesFlowState>(
            builder: (context, state) {
              if (state is ReadAdminRangeSalesFlowLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is ReadAdminRangeSalesFlowError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          state.message,
                          style: const TextStyle(color: Colors.red, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: context
                              .read<ReadAdminRangeSalesFlowCubit>()
                              .loadReport,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (state is ReadAdminRangeSalesFlowSuccess) {
                final result = state.result;
                return SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1440),
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    BranchSalesTotalsCard(result: result),
                                    const SizedBox(height: 20),
                                    BranchCreditControlCard(result: result),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 5,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    BranchCashFlowTotalsCard(result: result),
                                    if (result.expenses != null) ...[
                                      const SizedBox(height: 20),
                                      BranchExpensesTotalsCard(result: result),
                                    ],
                                    const SizedBox(height: 20),
                                    BranchReceiptsTotalsCard(result: result),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (result.branchBreakdown.length > 1) ...[
                            const SizedBox(height: 20),
                            BranchBreakdownSectionCard(
                              branches: result.branchBreakdown,
                            ),
                          ],
                          const SizedBox(height: 48),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ],
    );
  }
}
