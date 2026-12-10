import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:kardex_business/src/services/exceptions/http_exceptions.dart';
import 'package:kardex_business/src/services/http_service.dart';
import 'package:kardex_business/src/tools/http_tool.dart';

class BankAccountsDataSource with HttpService {
  BankAccountsDataSource._();
  static final BankAccountsDataSource instance = BankAccountsDataSource._();
  factory BankAccountsDataSource() {
    return instance;
  }

  final _endpoint = '/bank-accounts';

  Future<Map<String, dynamic>> getAllBankAccounts({
    bool onlyActive = false,
  }) async {
    final uri = HttpTools.generateUri(
      _endpoint,
      queryParameters: {
        'onlyActive': onlyActive.toString(),
      },
    );
    final headers = HttpTools.generateAuthHeaders();
    return getQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>?> getBankAccountById(String bankAccountId) async {
    final uri = HttpTools.generateUri('$_endpoint/$bankAccountId');
    final headers = HttpTools.generateAuthHeaders();
    return getQuery(uri, headers: headers);
  }

  Future<Map<String, dynamic>> createBankAccount(
    Map<String, dynamic> body,
  ) async {
    final uri = HttpTools.generateUri(_endpoint);
    final headers = HttpTools.generateAuthHeaders();
    return postQuery(uri, body, headers: headers);
  }

  Future<Map<String, dynamic>?> updateBankAccountById(
    String bankAccountId,
    Map<String, dynamic> body,
  ) async {
    final uri = HttpTools.generateUri('$_endpoint/$bankAccountId');
    final headers = HttpTools.generateAuthHeaders();
    return patchQuery(uri, body: body, headers: headers);
  }

  Future<Map<String, dynamic>?> deleteBankAccountById(
    String bankAccountId,
  ) async {
    final uri = HttpTools.generateUri('$_endpoint/$bankAccountId');
    final headers = HttpTools.generateAuthHeaders();
    return deleteQuery(uri, headers: headers);
  }

  Future<List<Map<String, dynamic>>> applyCountryPreset(
    String countryCode,
  ) async {
    final normalized = countryCode.trim().toUpperCase();
    final uri = HttpTools.generateUri('$_endpoint/presets/$normalized');
    final headers = {
      'Content-Type': 'application/json',
      ...HttpTools.generateTenantHeaders(),
      ...HttpTools.generateAuthHeaders(),
    };

    late http.Response response;
    try {
      response = await http.post(uri, body: jsonEncode({}), headers: headers);
    } catch (error) {
      throw NoInternetException({'message': error.toString()});
    }

    final utf8Body = utf8.decode(response.bodyBytes);
    final decoded = jsonDecode(utf8Body);

    if (response.statusCode >= 500) {
      throw ServerException(
        decoded is Map<String, dynamic> ? decoded : {'message': utf8Body},
      );
    }
    if (response.statusCode == 401) {
      throw UnauthorizedException(
        decoded is Map<String, dynamic> ? decoded : {'message': utf8Body},
      );
    }
    if (response.statusCode == 403) {
      throw ForbiddenException(
        decoded is Map<String, dynamic> ? decoded : {'message': utf8Body},
      );
    }
    if (response.statusCode >= 400) {
      throw BadRequestException(
        decoded is Map<String, dynamic> ? decoded : {'message': utf8Body},
        response.statusCode,
      );
    }

    if (decoded is List) {
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    }
    if (decoded is Map<String, dynamic> && decoded['data'] is List) {
      return (decoded['data'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    }
    return const [];
  }
}
