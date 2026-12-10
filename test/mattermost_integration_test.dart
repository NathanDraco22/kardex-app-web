import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('MattermostIntegration', () {
    test('defaults del contrato', () {
      const mattermost = MattermostIntegration();

      expect(mattermost.isActive, isFalse);
      expect(mattermost.url, '');
      expect(mattermost.botToken, '');
      expect(mattermost.reportId, '');
      expect(mattermost.adjustmentId, '');
    });

    test('fromJson completo', () {
      final mattermost = MattermostIntegration.fromJson({
        'isActive': true,
        'url': 'https://mm.example.com',
        'botToken': 'token-123',
        'reportId': 'canal-reportes',
        'adjustmentId': 'canal-ajustes',
      });

      expect(mattermost.isActive, isTrue);
      expect(mattermost.url, 'https://mm.example.com');
      expect(mattermost.botToken, 'token-123');
      expect(mattermost.reportId, 'canal-reportes');
      expect(mattermost.adjustmentId, 'canal-ajustes');
    });

    test('fromJson incompleto usa defaults', () {
      final mattermost = MattermostIntegration.fromJson({});

      expect(mattermost.isActive, isFalse);
      expect(mattermost.url, '');
      expect(mattermost.botToken, '');
      expect(mattermost.reportId, '');
      expect(mattermost.adjustmentId, '');
    });

    test('toJson serializa todos los campos', () {
      const mattermost = MattermostIntegration(
        isActive: true,
        url: 'https://mm.example.com',
        botToken: 'token-123',
        reportId: 'canal-reportes',
        adjustmentId: 'canal-ajustes',
      );

      expect(mattermost.toJson(), {
        'isActive': true,
        'url': 'https://mm.example.com',
        'botToken': 'token-123',
        'reportId': 'canal-reportes',
        'adjustmentId': 'canal-ajustes',
      });
    });

    test('copyWith reemplaza todos los campos', () {
      const original = MattermostIntegration(
        isActive: false,
        url: 'https://viejo.example.com',
        botToken: 'viejo',
        reportId: 'viejo-reporte',
        adjustmentId: 'viejo-ajuste',
      );

      final copia = original.copyWith(
        isActive: true,
        url: 'https://nuevo.example.com',
        botToken: 'nuevo',
        reportId: 'nuevo-reporte',
        adjustmentId: 'nuevo-ajuste',
      );

      expect(copia.isActive, isTrue);
      expect(copia.url, 'https://nuevo.example.com');
      expect(copia.botToken, 'nuevo');
      expect(copia.reportId, 'nuevo-reporte');
      expect(copia.adjustmentId, 'nuevo-ajuste');
    });

    test('copyWith sin argumentos conserva los valores', () {
      const original = MattermostIntegration(
        isActive: true,
        url: 'https://mm.example.com',
        botToken: 'token',
        reportId: 'reporte',
        adjustmentId: 'ajuste',
      );

      final copia = original.copyWith();

      expect(copia.isActive, original.isActive);
      expect(copia.url, original.url);
      expect(copia.botToken, original.botToken);
      expect(copia.reportId, original.reportId);
      expect(copia.adjustmentId, original.adjustmentId);
    });
  });
}
