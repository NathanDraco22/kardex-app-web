import 'package:kardex_business/src/data/data.dart';
import 'package:kardex_business/src/domain/models/fiscal_authorization/fiscal_authorization_model.dart';
import 'package:kardex_business/src/domain/responses/list_responses.dart';

class FiscalAuthorizationsRepository {
  final FiscalAuthorizationsDataSource dataSource;

  FiscalAuthorizationsRepository(this.dataSource);

  List<FiscalAuthorizationInDb> _authorizations = [];

  List<FiscalAuthorizationInDb> get authorizations => _authorizations;

  Future<List<FiscalAuthorizationInDb>> getAllAuthorizations({
    String? branchId,
    String? documentType,
    String? status,
  }) async {
    final results = await dataSource.getAllAuthorizations(
      branchId: branchId,
      documentType: documentType,
      status: status,
    );
    final response = ListResponse<FiscalAuthorizationInDb>.fromJson(
      results,
      FiscalAuthorizationInDb.fromJson,
    );
    _authorizations = response.data;
    return _authorizations;
  }

  Future<FiscalAuthorizationInDb> createAuthorization(
    CreateFiscalAuthorization body,
  ) async {
    final result = await dataSource.createAuthorization(body.toJson());
    final created = FiscalAuthorizationInDb.fromJson(result);
    _authorizations = [created, ..._authorizations];
    return created;
  }

  Future<FiscalAuthorizationInDb> activateAuthorization(
    String authorizationId,
  ) async {
    final result = await dataSource.activateAuthorization(authorizationId);
    final updated = FiscalAuthorizationInDb.fromJson(result);
    _authorizations = _authorizations.map((item) {
      if (item.id == authorizationId) {
        return updated;
      }
      if (item.branchId == updated.branchId &&
          item.documentType == updated.documentType &&
          item.status == FiscalAuthorizationStatus.active) {
        return item.copyWith(status: FiscalAuthorizationStatus.next);
      }
      return item;
    }).toList();
    return updated;
  }

  Future<FiscalAuthorizationInDb> reconcileSequence(
    String authorizationId,
    ReconcileSequenceRequest body,
  ) async {
    final result = await dataSource.reconcileSequence(
      authorizationId,
      body.toJson(),
    );
    final updated = FiscalAuthorizationInDb.fromJson(result);
    final index = _authorizations.indexWhere((a) => a.id == authorizationId);
    if (index != -1) {
      _authorizations[index] = updated;
    }
    return updated;
  }

  Future<UnusedRangeReport> getUnusedReport(String authorizationId) async {
    final result = await dataSource.getUnusedReport(authorizationId);
    return UnusedRangeReport.fromJson(result);
  }

  Future<FiscalAuthorizationInDb> deleteAuthorization(
    String authorizationId,
  ) async {
    final result = await dataSource.deleteAuthorization(authorizationId);
    final deleted = FiscalAuthorizationInDb.fromJson(result);
    _authorizations.removeWhere((a) => a.id == authorizationId);
    return deleted;
  }
}
