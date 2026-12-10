part of 'read_admin_range_sales_flow_cubit.dart';

sealed class ReadAdminRangeSalesFlowState {}

final class ReadAdminRangeSalesFlowInitial extends ReadAdminRangeSalesFlowState {}

final class ReadAdminRangeSalesFlowLoading extends ReadAdminRangeSalesFlowState {}

final class ReadAdminRangeSalesFlowSuccess extends ReadAdminRangeSalesFlowState {
  final TotalsResult result;

  ReadAdminRangeSalesFlowSuccess(this.result);
}

final class ReadAdminRangeSalesFlowError extends ReadAdminRangeSalesFlowState {
  final String message;

  ReadAdminRangeSalesFlowError(this.message);
}
