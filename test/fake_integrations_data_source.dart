import 'package:kardex_business/kardex_business.dart';

/// DataSource falso para probar [IntegrationsRepository] sin hacer HTTP.
///
/// Implementa solo los métodos que ejercitan los tests; cualquier otra llamada
/// cae en [noSuchMethod] y falla de forma explícita.
class FakeIntegrationsDataSource implements IntegrationsDataSource {
  Map<String, dynamic> allResponse = {
    'count': 0,
    'data': <dynamic>[],
  };

  Map<String, dynamic>? updateResponse;

  int telegramCalls = 0;
  int mattermostCalls = 0;
  int discordCalls = 0;
  String? lastUpdateId;
  Map<String, dynamic>? lastUpdateBody;

  @override
  Future<Map<String, dynamic>> getAllIntegrations() async => allResponse;

  @override
  Future<Map<String, dynamic>?> updateIntegrationById(
    String integrationId,
    Map<String, dynamic> body,
  ) async {
    lastUpdateId = integrationId;
    lastUpdateBody = body;
    return updateResponse;
  }

  @override
  Future<void> sendTelegramTestNotification() async {
    telegramCalls++;
  }

  @override
  Future<void> sendMattermostTestNotification() async {
    mattermostCalls++;
  }

  @override
  Future<void> sendDiscordTestNotification() async {
    discordCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError(
      'FakeIntegrationsDataSource no implementa ${invocation.memberName}',
    );
  }
}
