import 'package:kardex_business/kardex_business.dart';

sealed class FiscalSalesReportState {
  const FiscalSalesReportState();
}

final class FiscalSalesReportInitial extends FiscalSalesReportState {
  const FiscalSalesReportInitial();
}

final class FiscalSalesReportLoading extends FiscalSalesReportState {
  const FiscalSalesReportLoading();
}

final class FiscalSalesReportSuccess extends FiscalSalesReportState {
  const FiscalSalesReportSuccess(this.report);

  final FiscalSalesReport report;
}

final class FiscalSalesReportFailure extends FiscalSalesReportState {
  const FiscalSalesReportFailure(this.message);

  final String message;
}
