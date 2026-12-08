import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('DiscordIntegration', () {
    test('defaults del contrato', () {
      const discord = DiscordIntegration();

      expect(discord.isActive, isFalse);
      expect(discord.reportWebhookUrl, '');
      expect(discord.adjustmentWebhookUrl, '');
    });

    test('fromJson completo', () {
      final discord = DiscordIntegration.fromJson({
        'isActive': true,
        'reportWebhookUrl': 'https://discord.com/api/webhooks/1/report',
        'adjustmentWebhookUrl': 'https://discord.com/api/webhooks/2/ajuste',
      });

      expect(discord.isActive, isTrue);
      expect(discord.reportWebhookUrl, 'https://discord.com/api/webhooks/1/report');
      expect(
        discord.adjustmentWebhookUrl,
        'https://discord.com/api/webhooks/2/ajuste',
      );
    });

    test('fromJson incompleto usa defaults', () {
      final discord = DiscordIntegration.fromJson({});

      expect(discord.isActive, isFalse);
      expect(discord.reportWebhookUrl, '');
      expect(discord.adjustmentWebhookUrl, '');
    });

    test('fromJson con claves nulas usa defaults', () {
      final discord = DiscordIntegration.fromJson({
        'isActive': null,
        'reportWebhookUrl': null,
        'adjustmentWebhookUrl': null,
      });

      expect(discord.isActive, isFalse);
      expect(discord.reportWebhookUrl, '');
      expect(discord.adjustmentWebhookUrl, '');
    });

    test('toJson serializa todos los campos', () {
      const discord = DiscordIntegration(
        isActive: true,
        reportWebhookUrl: 'https://discord.com/api/webhooks/1/report',
        adjustmentWebhookUrl: 'https://discord.com/api/webhooks/2/ajuste',
      );

      expect(discord.toJson(), {
        'isActive': true,
        'reportWebhookUrl': 'https://discord.com/api/webhooks/1/report',
        'adjustmentWebhookUrl': 'https://discord.com/api/webhooks/2/ajuste',
      });
    });

    test('copyWith reemplaza todos los campos', () {
      const original = DiscordIntegration(
        isActive: false,
        reportWebhookUrl: 'https://discord.com/api/webhooks/1/viejo',
        adjustmentWebhookUrl: 'https://discord.com/api/webhooks/2/viejo',
      );

      final copia = original.copyWith(
        isActive: true,
        reportWebhookUrl: 'https://discord.com/api/webhooks/1/nuevo',
        adjustmentWebhookUrl: 'https://discord.com/api/webhooks/2/nuevo',
      );

      expect(copia.isActive, isTrue);
      expect(
        copia.reportWebhookUrl,
        'https://discord.com/api/webhooks/1/nuevo',
      );
      expect(
        copia.adjustmentWebhookUrl,
        'https://discord.com/api/webhooks/2/nuevo',
      );
    });

    test('copyWith sin argumentos conserva los valores', () {
      const original = DiscordIntegration(
        isActive: true,
        reportWebhookUrl: 'https://discord.com/api/webhooks/1/report',
        adjustmentWebhookUrl: 'https://discord.com/api/webhooks/2/ajuste',
      );

      final copia = original.copyWith();

      expect(copia.isActive, original.isActive);
      expect(copia.reportWebhookUrl, original.reportWebhookUrl);
      expect(copia.adjustmentWebhookUrl, original.adjustmentWebhookUrl);
    });
  });
}
