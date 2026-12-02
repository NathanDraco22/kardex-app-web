import 'package:kardex_business/src/data/purchase_entries_data_source.dart';
import 'package:kardex_business/src/domain/models/purchase_entry/purchase_entry_model.dart';
import 'package:kardex_business/src/domain/query_params/purchase_entry_query_params.dart';
import 'package:kardex_business/src/domain/responses/list_responses.dart';
import 'package:kardex_business/src/tools/reactive_repo/reactive_repository.dart';

/// Fuente de verdad del módulo de entradas por compra.
///
/// Mapea JSON a modelos y notifica altas/cambios/bajas al
/// [ReactiveRepository.eventStream] para que la lista y el detalle se
/// actualicen sin refetch manual.
class PurchaseEntriesRepository
    with ReactiveRepository<PurchaseEntryInDb> {
  final PurchaseEntriesDataSource dataSource;

  PurchaseEntriesRepository(this.dataSource);

  Future<PurchaseEntryInDb> createPurchaseEntry(
    CreatePurchaseEntry request,
  ) async {
    final result = await dataSource.createPurchaseEntry(request.toJson());
    final item = PurchaseEntryInDb.fromJson(result);
    notifyItemCreated(item);
    return item;
  }

  Future<List<PurchaseEntrySummaryInDb>> getPurchaseEntries(
    PurchaseEntryQueryParams params,
  ) async {
    final result = await dataSource.getPurchaseEntries(params.toMap());
    final response = ListResponse<PurchaseEntrySummaryInDb>.fromJson(
      result,
      PurchaseEntrySummaryInDb.fromJson,
    );
    return response.data;
  }

  Future<PurchaseEntryInDb> getPurchaseEntryById(String id) async {
    final result = await dataSource.getPurchaseEntryById(id);
    return PurchaseEntryInDb.fromJson(result);
  }

  Future<PurchaseEntryInDb> updatePurchaseEntry(
    String id,
    UpdatePurchaseEntry request,
  ) async {
    final result = await dataSource.updatePurchaseEntry(id, request.toJson());
    final item = PurchaseEntryInDb.fromJson(result);
    notifyItemUpdated(item);
    return item;
  }

  Future<PurchaseEntryInDb> deletePurchaseEntry(String id) async {
    final result = await dataSource.deletePurchaseEntry(id);
    final item = PurchaseEntryInDb.fromJson(result);
    notifyItemDeleted(item);
    return item;
  }

  Future<PurchaseEntryInDb> approvePurchaseEntry(
    String id, {
    bool? useKardex,
    bool? registerAsExpense,
  }) async {
    final body = ApprovePurchaseEntry(
      useKardex: useKardex,
      registerAsExpense: registerAsExpense,
    ).toJson();
    final result = await dataSource.approvePurchaseEntry(id, body);
    final item = PurchaseEntryInDb.fromJson(result);
    notifyItemUpdated(item);
    return item;
  }

  Future<PurchaseEntryInDb> cancelPurchaseEntry(
    String id, {
    String? reason,
  }) async {
    final result = await dataSource.cancelPurchaseEntry(
      id,
      CancelPurchaseEntry(reason: reason ?? '').toJson(),
    );
    final item = PurchaseEntryInDb.fromJson(result);
    notifyItemUpdated(item);
    return item;
  }
}
