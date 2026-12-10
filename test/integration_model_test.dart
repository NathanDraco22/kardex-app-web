import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

Map<String, dynamic> _documentoBase({
  Map<String, dynamic>? mattermost,
  Map<String, dynamic>? discord,
}) {
  final json = <String, dynamic>{
    'id': 'Default',
    'telegram': {
      'isActive': true,
      'reportId': 'tg-reporte',
      'adjustmentId': 'tg-ajuste',
    },
    'createdAt': 1700000000000,
    'updatedAt': 1700000001000,
  };
  if (mattermost != null) {
    json['mattermost'] = mattermost;
  }
  if (discord != null) {
    json['discord'] = discord;
  }
  return json;
}

void main() {
  group('IntegrationModel', () {
    test('fromJson sin clave mattermost usa defaults', () {
      final integration = IntegrationModel.fromJson(_documentoBase());

      expect(integration.id, 'Default');
      expect(integration.telegram.reportId, 'tg-reporte');
      expect(integration.mattermost.isActive, isFalse);
      expect(integration.mattermost.url, '');
      expect(integration.mattermost.botToken, '');
      expect(integration.mattermost.reportId, '');
      expect(integration.mattermost.adjustmentId, '');
    });

    test('fromJson sin clave discord usa defaults', () {
      final integration = IntegrationModel.fromJson(_documentoBase());

      expect(integration.discord.isActive, isFalse);
      expect(integration.discord.reportWebhookUrl, '');
      expect(integration.discord.adjustmentWebhookUrl, '');
    });

    test('fromJson con discord mapea sus campos', () {
      final integration = IntegrationModel.fromJson(
        _documentoBase(
          discord: {
            'isActive': true,
            'reportWebhookUrl': 'https://discord.com/api/webhooks/1/report',
            'adjustmentWebhookUrl': 'https://discord.com/api/webhooks/2/ajuste',
          },
        ),
      );

      expect(integration.discord.isActive, isTrue);
      expect(
        integration.discord.reportWebhookUrl,
        'https://discord.com/api/webhooks/1/report',
      );
      expect(
        integration.discord.adjustmentWebhookUrl,
        'https://discord.com/api/webhooks/2/ajuste',
      );
    });

    test('fromJson con mattermost mapea sus campos', () {
      final integration = IntegrationModel.fromJson(
        _documentoBase(
          mattermost: {
            'isActive': true,
            'url': 'https://mm.example.com',
            'botToken': 'token-123',
            'reportId': 'canal-reportes',
            'adjustmentId': 'canal-ajustes',
          },
        ),
      );

      expect(integration.mattermost.isActive, isTrue);
      expect(integration.mattermost.url, 'https://mm.example.com');
      expect(integration.mattermost.botToken, 'token-123');
      expect(integration.mattermost.reportId, 'canal-reportes');
      expect(integration.mattermost.adjustmentId, 'canal-ajustes');
    });

    test('toJson incluye telegram, mattermost y discord', () {
      final integration = IntegrationModel(
        id: 'Default',
        telegram: TelegramIntegration(
          isActive: true,
          reportId: 'tg-reporte',
          adjustmentId: 'tg-ajuste',
        ),
        mattermost: const MattermostIntegration(
          isActive: true,
          url: 'https://mm.example.com',
          botToken: 'token-123',
          reportId: 'canal-reportes',
          adjustmentId: 'canal-ajustes',
        ),
        discord: const DiscordIntegration(
          isActive: true,
          reportWebhookUrl: 'https://discord.com/api/webhooks/1/report',
          adjustmentWebhookUrl: 'https://discord.com/api/webhooks/2/ajuste',
        ),
        createdAt: 1700000000000,
      );

      expect(integration.toJson(), {
        'id': 'Default',
        'telegram': {
          'isActive': true,
          'reportId': 'tg-reporte',
          'adjustmentId': 'tg-ajuste',
        },
        'mattermost': {
          'isActive': true,
          'url': 'https://mm.example.com',
          'botToken': 'token-123',
          'reportId': 'canal-reportes',
          'adjustmentId': 'canal-ajustes',
        },
        'discord': {
          'isActive': true,
          'reportWebhookUrl': 'https://discord.com/api/webhooks/1/report',
          'adjustmentWebhookUrl': 'https://discord.com/api/webhooks/2/ajuste',
        },
        'createdAt': 1700000000000,
        'updatedAt': null,
      });
    });

    test('toJson sin discord serializa sus defaults', () {
      final integration = IntegrationModel(
        id: 'Default',
        telegram: TelegramIntegration(isActive: true),
        createdAt: 1700000000000,
      );

      expect(integration.toJson()['discord'], {
        'isActive': false,
        'reportWebhookUrl': '',
        'adjustmentWebhookUrl': '',
      });
    });
  });

  group('UpdateIntegration', () {
    test('solo telegram', () {
      final update = UpdateIntegration(
        telegram: TelegramIntegration(
          isActive: true,
          reportId: 'tg-reporte',
          adjustmentId: 'tg-ajuste',
        ),
      );

      expect(update.toJson(), {
        'telegram': {
          'isActive': true,
          'reportId': 'tg-reporte',
          'adjustmentId': 'tg-ajuste',
        },
      });
      expect(update.toJson().containsKey('mattermost'), isFalse);
    });

    test('solo mattermost', () {
      final update = UpdateIntegration(
        mattermost: const MattermostIntegration(
          isActive: true,
          url: 'https://mm.example.com',
          botToken: 'token-123',
          reportId: 'canal-reportes',
          adjustmentId: 'canal-ajustes',
        ),
      );

      expect(update.toJson(), {
        'mattermost': {
          'isActive': true,
          'url': 'https://mm.example.com',
          'botToken': 'token-123',
          'reportId': 'canal-reportes',
          'adjustmentId': 'canal-ajustes',
        },
      });
      expect(update.toJson().containsKey('telegram'), isFalse);
    });

    test('ambos proveedores', () {
      final update = UpdateIntegration(
        telegram: TelegramIntegration(isActive: true, reportId: 'tg'),
        mattermost: const MattermostIntegration(isActive: true, url: 'https://mm'),
      );

      final json = update.toJson();

      expect(json.keys.toSet(), {'telegram', 'mattermost'});
      expect(json['telegram']['isActive'], isTrue);
      expect(json['mattermost']['isActive'], isTrue);
    });

    test('solo discord', () {
      final update = UpdateIntegration(
        discord: const DiscordIntegration(
          isActive: true,
          reportWebhookUrl: 'https://discord.com/api/webhooks/1/report',
          adjustmentWebhookUrl: '',
        ),
      );

      expect(update.toJson(), {
        'discord': {
          'isActive': true,
          'reportWebhookUrl': 'https://discord.com/api/webhooks/1/report',
          'adjustmentWebhookUrl': '',
        },
      });
      expect(update.toJson().containsKey('telegram'), isFalse);
      expect(update.toJson().containsKey('mattermost'), isFalse);
    });

    test('los tres proveedores', () {
      final update = UpdateIntegration(
        telegram: TelegramIntegration(isActive: true, reportId: 'tg'),
        mattermost: const MattermostIntegration(isActive: true, url: 'https://mm'),
        discord: const DiscordIntegration(
          isActive: true,
          reportWebhookUrl: 'https://discord.com/api/webhooks/1/report',
        ),
      );

      expect(update.toJson().keys.toSet(), {'telegram', 'mattermost', 'discord'});
      expect(update.toJson()['discord']['isActive'], isTrue);
    });

    test('vacío serializa un mapa vacío', () {
      expect(UpdateIntegration().toJson(), isEmpty);
    });
  });
}
