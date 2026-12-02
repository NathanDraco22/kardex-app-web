part of 'write_purchase_entry_cubit.dart';

sealed class WritePurchaseEntryState {
  const WritePurchaseEntryState();
}

final class WritePurchaseEntryInitial extends WritePurchaseEntryState {}

final class WritingPurchaseEntry extends WritePurchaseEntryState {}

sealed class WritePurchaseEntrySuccess extends WritePurchaseEntryState {
  const WritePurchaseEntrySuccess(this.item);

  final PurchaseEntryInDb item;
}

final class PurchaseEntryCreated extends WritePurchaseEntrySuccess {
  const PurchaseEntryCreated(super.item);
}

final class PurchaseEntryUpdated extends WritePurchaseEntrySuccess {
  const PurchaseEntryUpdated(super.item);
}

final class PurchaseEntryDeleted extends WritePurchaseEntrySuccess {
  const PurchaseEntryDeleted(super.item);
}

final class PurchaseEntryApproved extends WritePurchaseEntrySuccess {
  const PurchaseEntryApproved(super.item);
}

final class PurchaseEntryCancelled extends WritePurchaseEntrySuccess {
  const PurchaseEntryCancelled(super.item);
}

final class WritePurchaseEntryError extends WritePurchaseEntryState {
  const WritePurchaseEntryError(this.message);

  final String message;
}
