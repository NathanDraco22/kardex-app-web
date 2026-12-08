import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/settings/view/integrations/integrations_screen.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_integrations_data_source.dart';

const _token = 'token-secreto-9876';
const _discordToken = 'super-secreto-1234';
const _discordReport =
    'https://discord.com/api/webhooks/123/super-secreto-1234';
const _discordAdjust =
    'https://discord.com/api/webhooks/456/ajuste-secreto-5678';

({
  FakeIntegrationsDataSource dataSource,
  IntegrationsRepository repository,
}) _setup({
  required bool mattermostActive,
  String url = '',
  String botToken = '',
  bool discordActive = false,
  String reportWebhookUrl = '',
  String adjustmentWebhookUrl = '',
}) {
  final dataSource = FakeIntegrationsDataSource();
  dataSource.allResponse = {
    'count': 1,
    'data': [
      {
        'id': 'Default',
        'telegram': {
          'isActive': true,
          'reportId': 'tg-reporte',
          'adjustmentId': 'tg-ajuste',
        },
        'mattermost': {
          'isActive': mattermostActive,
          'url': url,
          'botToken': botToken,
          'reportId': 'canal-reportes',
          'adjustmentId': 'canal-ajustes',
        },
        'discord': {
          'isActive': discordActive,
          'reportWebhookUrl': reportWebhookUrl,
          'adjustmentWebhookUrl': adjustmentWebhookUrl,
        },
        'createdAt': 1700000000000,
      },
    ],
  };
  return (
    dataSource: dataSource,
    repository: IntegrationsRepository(dataSource),
  );
}

Future<({
  FakeIntegrationsDataSource dataSource,
  IntegrationsRepository repository,
})> _pumpScreen(
  WidgetTester tester, {
  required bool mattermostActive,
  String url = '',
  String botToken = '',
  bool discordActive = false,
  String reportWebhookUrl = '',
  String adjustmentWebhookUrl = '',
}) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final setup = _setup(
    mattermostActive: mattermostActive,
    url: url,
    botToken: botToken,
    discordActive: discordActive,
    reportWebhookUrl: reportWebhookUrl,
    adjustmentWebhookUrl: adjustmentWebhookUrl,
  );

  await tester.pumpWidget(
    MaterialApp(
      home: RepositoryProvider<IntegrationsRepository>.value(
        value: setup.repository,
        child: const IntegrationsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return setup;
}

void main() {
  testWidgets(
      'muestra Telegram, Mattermost y Discord con sus botones y tokens enmascarados',
      (tester) async {
    await _pumpScreen(
      tester,
      mattermostActive: true,
      url: 'https://mm.example.com',
      botToken: _token,
      discordActive: true,
      reportWebhookUrl: _discordReport,
      adjustmentWebhookUrl: _discordAdjust,
    );

    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('Mattermost'), findsOneWidget);
    expect(find.text('Discord'), findsOneWidget);
    expect(find.text('Enviar Prueba'), findsNWidgets(3));
    expect(find.text('•••••• 9876'), findsOneWidget);
    expect(find.text(_token), findsNothing);

    // El webhook nunca se muestra completo: solo host, marca y últimos 4.
    expect(find.text('https://discord.com/api/webhooks/••••/1234'),
        findsOneWidget);
    expect(find.text('https://discord.com/api/webhooks/••••/5678'),
        findsOneWidget);
    expect(find.text(_discordReport), findsNothing);
    expect(find.text(_discordAdjust), findsNothing);
    expect(find.text(_discordToken), findsNothing);
  });

  testWidgets('el botón Enviar Prueba de Discord llama su endpoint',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
      reportWebhookUrl: _discordReport,
    );

    final discordCard = find.ancestor(
      of: find.text('Discord'),
      matching: find.byType(Card),
    );
    final testButton = find.descendant(
      of: discordCard,
      matching: find.text('Enviar Prueba'),
    );

    await tester.tap(testButton);
    await tester.pumpAndSettle();

    expect(setup.dataSource.discordCalls, 1);
    expect(setup.dataSource.telegramCalls, 0);
    expect(setup.dataSource.mattermostCalls, 0);
  });

  testWidgets('el diálogo Mattermost pide URL y token y bloquea Guardar vacío',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: true,
    );

    await tester.tap(find.byTooltip('Editar Mattermost'));
    await tester.pumpAndSettle();

    expect(find.text('Editar Mattermost'), findsOneWidget);
    expect(find.text('URL del servidor'), findsOneWidget);
    expect(find.text('Bot token'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('La URL del servidor es obligatoria'), findsOneWidget);
    expect(find.text('El bot token es obligatorio'), findsOneWidget);
    expect(find.text('Editar Mattermost'), findsOneWidget);
    expect(setup.dataSource.lastUpdateBody, isNull);
  });

  testWidgets('el diálogo Mattermost permite editar con URL y token válidos',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: true,
      url: 'https://mm.example.com',
      botToken: _token,
    );

    await tester.tap(find.byTooltip('Editar Mattermost'));
    await tester.pumpAndSettle();

    expect(find.text('Editar Mattermost'), findsOneWidget);
    expect(find.text('https://mm.example.com'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Editar Mattermost'), findsNothing);
    expect(setup.dataSource.lastUpdateId, 'Default');
    expect(setup.dataSource.lastUpdateBody?['mattermost']?['url'],
        'https://mm.example.com');
    expect(setup.dataSource.lastUpdateBody?['mattermost']?['botToken'], _token);
  });

  testWidgets('el diálogo Discord muestra ambos campos de webhook',
      (tester) async {
    await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
      reportWebhookUrl: _discordReport,
      adjustmentWebhookUrl: _discordAdjust,
    );

    await tester.tap(find.byTooltip('Editar Discord'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    expect(find.text('Editar Discord'), findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.text('Webhook reportes')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('Webhook ajustes')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      findsNWidgets(2),
    );
  });

  testWidgets('el diálogo Discord bloquea Guardar sin webhooks si está activo',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
    );

    await tester.tap(find.byTooltip('Editar Discord'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Configura al menos un webhook'), findsNWidgets(2));
    expect(find.text('Editar Discord'), findsOneWidget);
    expect(setup.dataSource.lastUpdateBody, isNull);
  });

  testWidgets('el diálogo Discord rechaza un host que no es oficial',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
    );

    await tester.tap(find.byTooltip('Editar Discord'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'https://evil.com/api/webhooks/1/x');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('El host debe ser de Discord (discord.com)'),
        findsOneWidget);
    expect(find.text('Editar Discord'), findsOneWidget);
    expect(setup.dataSource.lastUpdateBody, isNull);
  });

  testWidgets('el diálogo Discord rechaza http:// en el webhook',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
    );

    await tester.tap(find.byTooltip('Editar Discord'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(
      fields.at(0),
      'http://discord.com/api/webhooks/1/x',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('El webhook debe iniciar con https://'), findsOneWidget);
    expect(find.text('Editar Discord'), findsOneWidget);
    expect(setup.dataSource.lastUpdateBody, isNull);
  });

  testWidgets('el diálogo Discord rechaza rutas que no son un webhook completo',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
    );

    await tester.tap(find.byTooltip('Editar Discord'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(
      fields.at(1),
      'https://discord.com/api/v4/posts',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('El link debe ser /api/webhooks/<id>/<token>'),
        findsOneWidget);
    expect(find.text('Editar Discord'), findsOneWidget);
    expect(setup.dataSource.lastUpdateBody, isNull);
  });

  testWidgets('el diálogo Discord rechaza links incompletos y no guarda',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
    );

    for (final link in [
      'https://discord.com/api/webhooks/',
      'https://discord.com/api/webhooks/123',
    ]) {
      await tester.tap(find.byTooltip('Editar Discord'));
      await tester.pumpAndSettle();

      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), link);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('El link debe ser /api/webhooks/<id>/<token>'),
          findsOneWidget);
      expect(find.text('Editar Discord'), findsOneWidget);
      expect(setup.dataSource.lastUpdateBody, isNull);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('el diálogo Discord acepta un webhook con ?wait=true',
      (tester) async {
    const webhook = 'https://discord.com/api/webhooks/789/token-abc?wait=true';
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
    );
    setup.dataSource.updateResponse = {
      'id': 'Default',
      'telegram': {
        'isActive': true,
        'reportId': 'tg-reporte',
        'adjustmentId': 'tg-ajuste',
      },
      'discord': {
        'isActive': true,
        'reportWebhookUrl': webhook,
        'adjustmentWebhookUrl': '',
      },
      'createdAt': 1700000000000,
    };

    await tester.tap(find.byTooltip('Editar Discord'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), webhook);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Editar Discord'), findsNothing);
    expect(setup.dataSource.lastUpdateBody?['discord'], {
      'isActive': true,
      'reportWebhookUrl': webhook,
      'adjustmentWebhookUrl': '',
    });
  });

  testWidgets('el diálogo Discord permite guardar con webhook válido',
      (tester) async {
    final setup = await _pumpScreen(
      tester,
      mattermostActive: false,
      discordActive: true,
    );
    setup.dataSource.updateResponse = {
      'id': 'Default',
      'telegram': {
        'isActive': true,
        'reportId': 'tg-reporte',
        'adjustmentId': 'tg-ajuste',
      },
      'discord': {
        'isActive': true,
        'reportWebhookUrl': _discordReport,
        'adjustmentWebhookUrl': '',
      },
      'createdAt': 1700000000000,
    };

    await tester.tap(find.byTooltip('Editar Discord'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), _discordReport);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Editar Discord'), findsNothing);
    expect(setup.dataSource.lastUpdateId, 'Default');

    final body = setup.dataSource.lastUpdateBody;
    expect(body?.containsKey('telegram'), isFalse);
    expect(body?.containsKey('mattermost'), isFalse);
    expect(body?['discord'], {
      'isActive': true,
      'reportWebhookUrl': _discordReport,
      'adjustmentWebhookUrl': '',
    });
  });
}
