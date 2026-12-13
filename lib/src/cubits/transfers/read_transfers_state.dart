part of 'read_transfers_cubit.dart';

abstract class ReadTransfersState {}

class ReadTransfersInitial extends ReadTransfersState {}

class ReadTransfersLoading extends ReadTransfersState {}

class ReadTransfersSuccess extends ReadTransfersState {
  final List<TransferInDb> transfers;
  final int count;
  final Set<String> newTransferIds;
  final Set<String> updatedTransferIds;
  final bool isLoadingMore;
  final String? loadMoreError;

  ReadTransfersSuccess(
    this.transfers,
    this.count, {
    this.newTransferIds = const {},
    this.updatedTransferIds = const {},
    this.isLoadingMore = false,
    this.loadMoreError,
  });
}

class ReadTransfersError extends ReadTransfersState {
  final String message;

  ReadTransfersError(this.message);
}
