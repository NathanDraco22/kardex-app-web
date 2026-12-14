import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/src/cubits/fiscal_sales_report/fiscal_sales_report_state.dart';
import 'package:kardex_business/kardex_business.dart';

class FiscalSalesReportCubit extends Cubit<FiscalSalesReportState> {
  FiscalSalesReportCubit(this._reportsRepository)
    : super(const FiscalSalesReportInitial());

  final ReportsRepository _reportsRepository;

  Future<void> loadReport({
    required DateTime startDate,
    required DateTime endDate,
    String? branchId,
    String? documentType,
    bool includeInvalidated = true,
  }) async {
    emit(const FiscalSalesReportLoading());
    try {
      final normalizedStart = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      );
      final normalizedEnd = DateTime(
        endDate.year,
        endDate.month,
        endDate.day,
        23,
        59,
        59,
        999,
      );
      final report = await _reportsRepository.getFiscalSalesReport(
        startDate: normalizedStart,
        endDate: normalizedEnd,
        branchId: branchId,
        documentType: documentType,
        includeInvalidated: includeInvalidated,
      );
      emit(FiscalSalesReportSuccess(report));
    } catch (e) {
      emit(FiscalSalesReportFailure(e.toString()));
    }
  }
}
