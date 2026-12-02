import 'package:kardex_business/src/services/dio_http_service.dart';
import 'package:kardex_business/src/services/http_service.dart';
import 'package:kardex_business/src/tools/http_tool.dart';

/// Acceso HTTP a `/purchase-entries`.
///
/// Solo retorna `Map<String, dynamic>`; el repositorio mapea a modelos.
class PurchaseEntriesDataSource with HttpService, DioHttpService {
  PurchaseEntriesDataSource._();
  static final PurchaseEntriesDataSource instance =
      PurchaseEntriesDataSource._();
  factory PurchaseEntriesDataSource() => instance;

  final _endpoint = "/purchase-entries";

  Future<Map<String, dynamic>> createPurchaseEntry(
    Map<String, dynamic> data,
  ) async {
    final uri = HttpTools.generateUri(_endpoint);
    final headers = HttpTools.generateAuthHeaders();
    return postQuery(uri, data, headers: headers);
  }

  Future<Map<String, dynamic>> getPurchaseEntries(
    Map<String, String> query,
  ) async {
    final uri = HttpTools.generateUri(
      _endpoint,
      queryParameters: query,
    );
    final headers = HttpTools.generateAuthHeaders();
    return getQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>> getPurchaseEntryById(String id) async {
    final uri = HttpTools.generateUri("$_endpoint/$id");
    final headers = HttpTools.generateAuthHeaders();
    return getQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>> updatePurchaseEntry(
    String id,
    Map<String, dynamic> data,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$id");
    final headers = HttpTools.generateAuthHeaders();
    return patchQuery(uri, body: data, headers: headers);
  }

  Future<Map<String, dynamic>> deletePurchaseEntry(String id) async {
    final uri = HttpTools.generateUri("$_endpoint/$id");
    final headers = HttpTools.generateAuthHeaders();
    return deleteQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>> approvePurchaseEntry(
    String id,
    Map<String, dynamic> data,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$id/approve");
    final headers = HttpTools.generateAuthHeaders();
    return postQuery(uri, data, headers: headers);
  }

  Future<Map<String, dynamic>> cancelPurchaseEntry(
    String id,
    Map<String, dynamic> data,
  ) async {
    final uri = HttpTools.generateUri("$_endpoint/$id/cancel");
    final headers = HttpTools.generateAuthHeaders();
    return postQuery(uri, data, headers: headers);
  }
}
