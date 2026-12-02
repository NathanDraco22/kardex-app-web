import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

import 'read_purchase_entries_cubit.dart' show mapPurchaseEntryErrorMessage;

part 'read_purchase_entry_detail_state.dart';

/// Cubit de detalle de una entrada por compra.
///
/// Escucha el stream reactivo para refrescar el documento abierto cuando se
/// edita, aprueba o cancela desde otra pantalla.
class ReadPurchaseEntryDetailCubit
    extends Cubit<ReadPurchaseEntryDetailState> {
  ReadPurchaseEntryDetailCubit({
    required this.repository,
    required this.purchaseEntryId,
  }) : super(ReadPurchaseEntryDetailInitial()) {
    _subscription = repository.eventStream.listen(_handleRepoEvent);
  }

  final PurchaseEntriesRepository repository;
  final String purchaseEntryId;

  StreamSubscription<RepoEvent<PurchaseEntryInDb>>? _subscription;

  Future<void> load({PurchaseEntryInDb? initialEntry}) async {
    if (initialEntry != null) {
      emit(ReadPurchaseEntryDetailSuccess(initialEntry));
    } else {
      emit(ReadPurchaseEntryDetailLoading());
    }

    try {
      final entry = await repository.getPurchaseEntryById(purchaseEntryId);
      if (isClosed) return;
      emit(ReadPurchaseEntryDetailSuccess(entry));
    } catch (error) {
      if (isClosed) return;
      if (state is ReadPurchaseEntryDetailSuccess) return;
      emit(
        ReadPurchaseEntryDetailError(
          mapPurchaseEntryErrorMessage(error),
        ),
      );
    }
  }

  Future<void> refresh() => load();

  void _handleRepoEvent(RepoEvent<PurchaseEntryInDb> event) {
    if (isClosed) return;

    switch (event) {
      case RepoItemCreated(:final item):
        _apply(item);
      case RepoItemUpdated(:final item):
        _apply(item);
      case RepoItemDeleted(:final item):
        if (item.id != purchaseEntryId) return;
        emit(
          const ReadPurchaseEntryDetailError(
            'La compra fue eliminada.',
          ),
        );
    }
  }

  void _apply(PurchaseEntryInDb item) {
    if (item.id != purchaseEntryId) return;
    emit(ReadPurchaseEntryDetailSuccess(item));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
