import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/src/cubits/user_reports/read_user_reports_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/user_operations_results/widgets/widgets.dart';

class UserOperationsResultsMobile extends StatefulWidget {
  const UserOperationsResultsMobile({
    super.key,
    this.countedCash,
    this.onCountedCashChanged,
    this.onOpenCashCounter,
  });

  final int? countedCash;
  final ValueChanged<int?>? onCountedCashChanged;
  final VoidCallback? onOpenCashCounter;

  @override
  State<UserOperationsResultsMobile> createState() => _UserOperationsResultsMobileState();
}

class _UserOperationsResultsMobileState extends State<UserOperationsResultsMobile> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        UserOperationsFilterBar(
          currentIndex: _currentIndex,
          onIndexChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          mode: UserOperationsFilterBarMode.mobile,
        ),
        Expanded(
          child: BlocBuilder<ReadUserReportsCubit, ReadUserReportsState>(
            builder: (context, state) {
              if (state is ReadUserReportsLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is ReadUserReportsError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(
                      state.message,
                      style: const TextStyle(color: Colors.red, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (state is ReadUserReportsSuccess) {
                final result = state.result;
                if (_currentIndex == 0) {
                  return SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      children: [
                        UserCashReconciliationCard(
                          result: result,
                          countedCash: widget.countedCash,
                          onCountedCashChanged:
                              widget.onCountedCashChanged ?? (_) {},
                          onOpenCashCounter: widget.onOpenCashCounter,
                        ),
                        const SizedBox(height: 14),
                        UserInvoicesTotalsCard(result: result, showProfit: false),
                        const SizedBox(height: 14),
                        DailyReceiptsTotalsCard(result: result),
                        const SizedBox(height: 14),
                        DailyCashFlowTotalsCard(result: result),
                        const SizedBox(height: 48),
                      ],
                    ),
                  );
                } else {
                  return DailyCashFlowArqueoView(result: result);
                }
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ],
    );
  }
}
