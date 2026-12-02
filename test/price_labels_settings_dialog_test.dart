import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/src/modules/settings/view/app_settings/price_labels_settings_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAppSettingsRepository implements AppSettingsRepository {
  _FakeAppSettingsRepository(this._settings);

  AppSettingModel _settings;
  UpdateAppSetting? lastUpdate;

  @override
  AppSettingModel? get currentAppSettings => _settings;

  @override
  Future<AppSettingModel> getCurrentAppSettings() async => _settings;

  @override
  Future<AppSettingModel> updateAppSettings(
    String appSettingId,
    UpdateAppSetting body,
  ) async {
    lastUpdate = body;
    _settings = _settings.copyWith(priceLabels: body.priceLabels);
    return _settings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('muestra seis niveles y guarda las etiquetas', (tester) async {
    final repository = _FakeAppSettingsRepository(
      const AppSettingModel(id: 'Default', createdAt: 0),
    );
    final cubit = AppSettingsCubit(repository);
    getIt.registerSingleton<AppSettingsCubit>(cubit);
    cubit.emit(AppSettingsLoaded(repository.currentAppSettings!));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPriceLabelsSettingsDialog(
              context,
              currentLabels: repository.currentAppSettings!.priceLabels,
              useExtraPrices: true,
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Nombre de los Precios'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(6));
    expect(find.text('Nivel 5'), findsOneWidget);
    expect(find.text('Nivel 6'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Público');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(repository.lastUpdate?.priceLabels?.price1, 'Público');
    expect(find.text('Nombre de los Precios'), findsNothing);
  });

  testWidgets('con precios extra apagados conserva price5 y price6',
      (tester) async {
    final initialLabels = PriceLabelsSettings.defaults.copyWith(
      price5: 'Mayoreo',
      price6: 'Especial',
    );
    final repository = _FakeAppSettingsRepository(
      AppSettingModel(
        id: 'Default',
        createdAt: 0,
        priceLabels: initialLabels,
      ),
    );
    final cubit = AppSettingsCubit(repository);
    getIt.registerSingleton<AppSettingsCubit>(cubit);
    cubit.emit(AppSettingsLoaded(repository.currentAppSettings!));

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPriceLabelsSettingsDialog(
              context,
              currentLabels: repository.currentAppSettings!.priceLabels,
              useExtraPrices: false,
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNWidgets(4));
    expect(find.text('Nivel 5'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'Público');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(repository.lastUpdate?.priceLabels?.price1, 'Público');
    expect(repository.lastUpdate?.priceLabels?.price5, 'Mayoreo');
    expect(repository.lastUpdate?.priceLabels?.price6, 'Especial');
  });
}
