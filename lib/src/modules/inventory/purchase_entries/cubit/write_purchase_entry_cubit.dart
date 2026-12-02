import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

import 'read_purchase_entries_cubit.dart' show mapPurchaseEntryErrorMessage;

part 'write_purchase_entry_state.dart';

/// Canal de escritura de entradas por compra.
///
/// Recibe únicamente DTOs; nunca conoce el ViewController de la pantalla.
class WritePurchaseEntryCubit extends Cubit<WritePurchaseEntryState> {
  WritePurchaseEntryCubit({required this.repository})
      : super(WritePurchaseEntryInitial());

  final PurchaseEntriesRepository repository;

  Future<void> create(CreatePurchaseEntry request) async {
    emit(WritingPurchaseEntry());
    try {
      final item = await repository.createPurchaseEntry(request);
      if (isClosed) return;
      emit(PurchaseEntryCreated(item));
      emit(WritePurchaseEntryInitial());
    } catch (error) {
      if (isClosed) return;
      emit(
        WritePurchaseEntryError(mapPurchaseEntryErrorMessage(error)),
      );
    }
  }

  Future<void> update(String id, UpdatePurchaseEntry request) async {
    emit(WritingPurchaseEntry());
    try {
      final item = await repository.updatePurchaseEntry(id, request);
      if (isClosed) return;
      emit(PurchaseEntryUpdated(item));
      emit(WritePurchaseEntryInitial());
    } catch (error) {
      if (isClosed) return;
      emit(
        WritePurchaseEntryError(mapPurchaseEntryErrorMessage(error)),
      );
    }
  }

  Future<void> delete(String id) async {
    emit(WritingPurchaseEntry());
    try {
      final item = await repository.deletePurchaseEntry(id);
      if (isClosed) return;
      emit(PurchaseEntryDeleted(item));
      emit(WritePurchaseEntryInitial());
    } catch (error) {
      if (isClosed) return;
      emit(
        WritePurchaseEntryError(mapPurchaseEntryErrorMessage(error)),
      );
    }
  }

  Future<void> approve(
    String id, {
    bool? useKardex,
    bool? registerAsExpense,
  }) async {
    emit(WritingPurchaseEntry());
    try {
      final item = await repository.approvePurchaseEntry(
        id,
        useKardex: useKardex,
        registerAsExpense: registerAsExpense,
      );
      if (isClosed) return;
      emit(PurchaseEntryApproved(item));
      emit(WritePurchaseEntryInitial());
    } catch (error) {
      if (isClosed) return;
      emit(
        WritePurchaseEntryError(mapPurchaseEntryErrorMessage(error)),
      );
    }
  }

  Future<void> cancel(String id, {String? reason}) async {
    emit(WritingPurchaseEntry());
    try {
      final item = await repository.cancelPurchaseEntry(id, reason: reason);
      if (isClosed) return;
      emit(PurchaseEntryCancelled(item));
      emit(WritePurchaseEntryInitial());
    } catch (error) {
      if (isClosed) return;
      emit(
        WritePurchaseEntryError(mapPurchaseEntryErrorMessage(error)),
      );
    }
  }
}
