import 'package:kardex_business/src/data/transfers_data_source.dart';
import 'package:kardex_business/src/domain/models/transfer/transfer_in_db.dart';
import 'package:kardex_business/src/domain/query_params/transfer_query_params.dart';
import 'package:kardex_business/src/domain/responses/list_responses.dart';
import 'package:kardex_business/src/tools/reactive_repo/reactive_repository.dart';

class TransfersRepository with ReactiveRepository<TransferInDb> {
  final TransfersDataSource dataSource;

  TransfersRepository(this.dataSource);

  Future<TransferInDb> createTransfer(CreateTransfer transfer) async {
    final res = await dataSource.createTransfer(transfer.toJson());

    final model = TransferInDb.fromJson(res);
    notifyItemCreated(model);

    return model;
  }

  Future<List<TransferInDb>> getAllTransfers(TransferQueryParams queryParams) async {
    final res = await dataSource.getAllTransfers(queryParams.toQueryMap());

    final response = ListResponse<TransferInDb>.fromJson(res, TransferInDb.fromJson);
    return response.data;
  }

  Future<TransferInDb> receiveTransfer(String id, ReceiveTransferIntent intent) async {
    final res = await dataSource.receiveTransfer(id, intent.toJson());
    final updated = TransferInDb.fromJson(res);
    notifyItemUpdated(updated);
    return updated;
  }

  Future<TransferInDb> cancelTransfer(String id, CancelTransferIntent intent) async {
    final res = await dataSource.cancelTransfer(id, intent.toJson());
    final updated = TransferInDb.fromJson(res);
    notifyItemUpdated(updated);
    return updated;
  }

  Future<TransferInDb> getTransferById(String id) async {
    final res = await dataSource.getTransferById(id);
    return TransferInDb.fromJson(res);
  }
}
