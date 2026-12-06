import 'package:kardex_business/src/services/http_service.dart';
import 'package:kardex_business/src/tools/http_tool.dart';

class FiscalAuthorizationsDataSource with HttpService {
  FiscalAuthorizationsDataSource._();
  static final FiscalAuthorizationsDataSource instance =
      FiscalAuthorizationsDataSource._();
  factory FiscalAuthorizationsDataSource() {
    return instance;
  }

  final _endpoint = "/fiscal/honduras/authorizations";

  Future<Map<String, dynamic>> getAllAuthorizations({
    String? branchId,
    String? documentType,
    String? status,
  }) async {
    final queryParameters = <String, String>{
      if (branchId != null && branchId.isNotEmpty) 'branchId': branchId,
      if (documentType != null && documentType.isNotEmpty)
        'documentType': documentType,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final uri = HttpTools.generateUri(
      _endpoint,
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final headers = HttpTools.generateAuthHeaders();
    return getQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>> createAuthorization(
    Map<String, dynamic> authorization,
  ) async {
    final uri = HttpTools.generateUri(_endpoint);
    final headers = HttpTools.generateAuthHeaders();
    return postQuery(uri, authorization, headers: headers);
  }

  Future<Map<String, dynamic>> activateAuthorization(
    String authorizationId,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$authorizationId/activate");
    final headers = HttpTools.generateAuthHeaders();
    return patchQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>> reconcileSequence(
    String authorizationId,
    Map<String, dynamic> body,
  ) async {
    final uri = HttpTools.generateUri(
      "$_endpoint/$authorizationId/reconcile-sequence",
    );
    final headers = HttpTools.generateAuthHeaders();
    return patchQuery(uri, body: body, headers: headers);
  }

  Future<Map<String, dynamic>> getUnusedReport(String authorizationId) async {
    final uri = HttpTools.generateUri(
      "$_endpoint/$authorizationId/unused-report",
    );
    final headers = HttpTools.generateAuthHeaders();
    return getQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>> deleteAuthorization(
    String authorizationId,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$authorizationId");
    final headers = HttpTools.generateAuthHeaders();
    return deleteQuery(uri, headers: headers);
  }
}
