import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

import 'fake_integrations_data_source.dart';

Map<String, dynamic> _integrationJson({
  String id = 'Default',
  String mattermostUrl = 'https://mm.example.com',
  String botToken = 'token-123',
  Map<String, dynamic>? discord,
}) {
  final json = <String, dynamic>{
    'id': id,
    'telegram': {
      'isActive': true,
      'reportId': 'tg-reporte',
      'adjustmentId': 'tg-ajuste',
    },
    'mattermost': {
      'isActive': true,
      'url': mattermostUrl,
      'botToken': botToken,
      'reportId': 'canal-reportes',
      'adjustmentId': 'canal-ajustes',
    },
    'createdAt': 1700000000000,
    'updatedAt': 1700000001000,
  };
  if (discord != null) {
    json['discord'] = discord;
  }
  return json;
}

void main() {
  group('IntegrationsRepository', () {
    late FakeIntegrationsDataSource dataSource;
    late IntegrationsRepository repository;

    setUp(() {
      dataSource = FakeIntegrationsDataSource();
      repository = IntegrationsRepository(dataSource);
    });

    test('getAllIntegrations mapea la lista y actualiza el caché', () async {
      dataSource.allResponse = {
        'count': 1,
        'data': [_integrationJson()],
      };

      final integrations = await repository.getAllIntegrations();

      expect(integrations, hasLength(1));
      expect(integrations.single.id, 'Default');
      expect(integrations.single.mattermost.url, 'https://mm.example.com');
      expect(integrations.single.mattermost.botToken, 'token-123');
      expect(repository.integrations, hasLength(1));
      expect(repository.integrations.single.mattermost.isActive, isTrue);
    });

    test('getAllIntegrations usa defaults de discord cuando falta', () async {
      dataSource.allResponse = {
        'count': 1,
        'data': [_integrationJson()],
      };

      final integrations = await repository.getAllIntegrations();

      expect(integrations.single.discord.isActive, isFalse);
      expect(integrations.single.discord.reportWebhookUrl, '');
      expect(integrations.single.discord.adjustmentWebhookUrl, '');
    });

    test('getAllIntegrations mapea discord cuando viene en el JSON', () async {
      dataSource.allResponse = {
        'count': 1,
        'data': [
          _integrationJson(
            discord: {
              'isActive': true,
              'reportWebhookUrl': 'https://discord.com/api/webhooks/1/report',
              'adjustmentWebhookUrl': 'https://discord.com/api/webhooks/2/ajuste',
            },
          ),
        ],
      };

      final integrations = await repository.getAllIntegrations();

      expect(integrations.single.discord.isActive, isTrue);
      expect(
        integrations.single.discord.reportWebhookUrl,
        'https://discord.com/api/webhooks/1/report',
      );
      expect(
        integrations.single.discord.adjustmentWebhookUrl,
        'https://discord.com/api/webhooks/2/ajuste',
      );
    });

    test('updateIntegrationById actualiza el elemento en caché', () async {
      dataSource.allResponse = {
        'count': 1,
        'data': [_integrationJson(mattermostUrl: 'https://viejo.example.com')],
      };
      await repository.getAllIntegrations();

      dataSource.updateResponse = _integrationJson(
        mattermostUrl: 'https://nuevo.example.com',
        botToken: 'nuevo-token',
      );
      final body = UpdateIntegration(
        mattermost: const MattermostIntegration(
          isActive: true,
          url: 'https://nuevo.example.com',
          botToken: 'nuevo-token',
          reportId: 'canal-reportes',
          adjustmentId: 'canal-ajustes',
        ),
      );

      final updated = await repository.updateIntegrationById('Default', body);

      expect(updated, isNotNull);
      expect(updated!.mattermost.url, 'https://nuevo.example.com');
      expect(updated.mattermost.botToken, 'nuevo-token');
      expect(dataSource.lastUpdateId, 'Default');
      expect(dataSource.lastUpdateBody, body.toJson());
      expect(repository.integrations.single.mattermost.url,
          'https://nuevo.example.com');
      expect(repository.integrations.single.mattermost.botToken, 'nuevo-token');
    });

    test('updateIntegrationById actualiza discord en caché', () async {
      dataSource.allResponse = {
        'count': 1,
        'data': [_integrationJson()],
      };
      await repository.getAllIntegrations();

      dataSource.updateResponse = _integrationJson(
        discord: {
          'isActive': true,
          'reportWebhookUrl': 'https://discord.com/api/webhooks/1/nuevo',
          'adjustmentWebhookUrl': 'https://discord.com/api/webhooks/2/nuevo',
        },
      );
      final body = UpdateIntegration(
        discord: const DiscordIntegration(
          isActive: true,
          reportWebhookUrl: 'https://discord.com/api/webhooks/1/nuevo',
          adjustmentWebhookUrl: 'https://discord.com/api/webhooks/2/nuevo',
        ),
      );

      final updated = await repository.updateIntegrationById('Default', body);

      expect(updated, isNotNull);
      expect(updated!.discord.isActive, isTrue);
      expect(dataSource.lastUpdateId, 'Default');
      expect(dataSource.lastUpdateBody, body.toJson());
      expect(
        repository.integrations.single.discord.reportWebhookUrl,
        'https://discord.com/api/webhooks/1/nuevo',
      );
      expect(
        repository.integrations.single.discord.adjustmentWebhookUrl,
        'https://discord.com/api/webhooks/2/nuevo',
      );
    });

    test('updateIntegrationById devuelve null si el backend no responde', () async {
      dataSource.updateResponse = null;

      final updated = await repository.updateIntegrationById(
        'Default',
        UpdateIntegration(
          mattermost: const MattermostIntegration(isActive: true),
        ),
      );

      expect(updated, isNull);
    });

    test('sendDiscordTestNotification delega en el data source', () async {
      await repository.sendDiscordTestNotification();

      expect(dataSource.discordCalls, 1);
      expect(dataSource.telegramCalls, 0);
      expect(dataSource.mattermostCalls, 0);
    });

    test('sendMattermostTestNotification delega en el data source', () async {
      await repository.sendMattermostTestNotification();

      expect(dataSource.mattermostCalls, 1);
      expect(dataSource.telegramCalls, 0);
    });

    test('sendTelegramTestNotification delega en el data source', () async {
      await repository.sendTelegramTestNotification();

      expect(dataSource.telegramCalls, 1);
      expect(dataSource.mattermostCalls, 0);
    });
  });
}
