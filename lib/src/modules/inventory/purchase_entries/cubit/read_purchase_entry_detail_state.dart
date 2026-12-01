part of 'read_purchase_entry_detail_cubit.dart';

sealed class ReadPurchaseEntryDetailState {
  const ReadPurchaseEntryDetailState();
}

final class ReadPurchaseEntryDetailInitial
    extends ReadPurchaseEntryDetailState {}

final class ReadPurchaseEntryDetailLoading
    extends ReadPurchaseEntryDetailState {}

final class ReadPurchaseEntryDetailSuccess
    extends ReadPurchaseEntryDetailState {
  const ReadPurchaseEntryDetailSuccess(this.entry);

  final PurchaseEntryInDb entry;
}

final class ReadPurchaseEntryDetailError extends ReadPurchaseEntryDetailState {
  const ReadPurchaseEntryDetailError(this.message);

  final String message;
}
