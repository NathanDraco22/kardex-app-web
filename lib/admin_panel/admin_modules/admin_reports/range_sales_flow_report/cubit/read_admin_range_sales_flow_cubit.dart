import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_admin_range_sales_flow_state.dart';

class ReadAdminRangeSalesFlowCubit extends Cubit<ReadAdminRangeSalesFlowState> {
  ReadAdminRangeSalesFlowCubit({
    required this.reportsRepository,
  }) : super(ReadAdminRangeSalesFlowInitial()) {
    final now = DateTime.now();
    startDate = DateTime(now.year, now.month, 1);
    endDate = DateTimeTool.getTodayMidnight();
  }

  final ReportsRepository reportsRepository;

  DateTime? startDate;
  DateTime? endDate;
  List<BranchInDb> selectedBranches = [];

  void setBranches(List<BranchInDb> branches) {
    selectedBranches = branches;
    loadReport();
  }

  Future<void> loadReport() async {
    if (startDate == null || endDate == null) return;
    emit(ReadAdminRangeSalesFlowLoading());
    try {
      final topEndDate = endDate!.add(const Duration(days: 1));
      final params = TotalsQueryParams()
        ..startDate = startDate
        ..endDate = topEndDate
        ..branchIds = selectedBranches.isEmpty
            ? null
            : selectedBranches.map((b) => b.id).toList()
        ..includeBranchBreakdown = true;

      final result = await reportsRepository.getTotalResultsByDateRange(params);
      emit(ReadAdminRangeSalesFlowSuccess(result));
    } catch (e) {
      emit(ReadAdminRangeSalesFlowError(e.toString()));
    }
  }

  void clearFilters() {
    final now = DateTime.now();
    startDate = DateTime(now.year, now.month, 1);
    endDate = DateTimeTool.getTodayMidnight();
    selectedBranches = [];
    loadReport();
  }
}
