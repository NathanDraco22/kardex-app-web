import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/settings/view/app_settings/app_settings_screen.dart';
import 'package:kardex_app_front/src/modules/settings/view/app_settings/widgets/variant_attributes_editor_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAppSettingsRepository implements AppSettingsRepository {
  _FakeAppSettingsRepository(this._settings);

  AppSettingModel _settings;

  @override
  AppSettingModel? get currentAppSettings => _settings;

  @override
  Future<AppSettingModel> getCurrentAppSettings() async => _settings;

  @override
  Future<AppSettingModel> updateAppSettings(
    String appSettingId,
    UpdateAppSetting body,
  ) async {
    _settings = _settings.copyWith(
      useProductVariants:
          body.useProductVariants ?? _settings.useProductVariants,
      variantAttributes: body.variantAttributes ?? _settings.variantAttributes,
    );
    return _settings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBranchesRepository implements BranchesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeServinRepository implements ServinRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  Future<void> registerSettingsDependencies(
    AppSettingModel initialSettings,
  ) async {
    final repository = _FakeAppSettingsRepository(initialSettings);
    final cubit = AppSettingsCubit(repository);
    getIt.registerSingleton<AppSettingsCubit>(cubit);
    cubit.emit(AppSettingsLoaded(initialSettings));
    getIt.registerSingleton<AuthCubit>(
      AuthCubit(
        authRepository: _FakeAuthRepository(),
        branchesRepository: _FakeBranchesRepository(),
        servinRepository: _FakeServinRepository(),
      ),
    );
  }
  testWidgets(
    'VariantAttributesEditorDialog permite agregar atributo con valores y confirmar la lista',
    (tester) async {
      List<VariantAttributeDefinition>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showVariantAttributesEditorDialog(
                    context,
                    initialAttributes: const [],
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('No hay atributos configurados'),
        findsOneWidget,
      );

      await tester.tap(find.text('Agregar atributo'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre del atributo'),
        '  Talla  ',
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor sugerido'),
        '  S  ',
      );
      await tester.tap(find.text('Agregar valor'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor sugerido'),
        'M',
      );
      await tester.tap(find.text('Agregar valor'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Agregar a la lista'));
      await tester.tap(find.text('Agregar a la lista'));
      await tester.pumpAndSettle();

      expect(find.text('Talla'), findsOneWidget);
      expect(find.text('S'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);

      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, hasLength(1));
      expect(result!.first.name, 'Talla');
      expect(result!.first.values, ['S', 'M']);
    },
  );

  testWidgets(
    'VariantAttributesEditorDialog valida duplicados case-insensitive y permite quitar valores',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      List<VariantAttributeDefinition>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showVariantAttributesEditorDialog(
                    context,
                    initialAttributes: const [
                      VariantAttributeDefinition(
                        name: 'Color',
                        values: ['Rojo', 'Azul'],
                      ),
                    ],
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Intentar agregar atributo con nombre duplicado (case-insensitive)
      await tester.tap(find.text('Agregar atributo'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre del atributo'),
        'color',
      );
      await tester.ensureVisible(find.text('Agregar a la lista'));
      await tester.tap(find.text('Agregar a la lista'));
      await tester.pumpAndSettle();

      expect(
        find.text('Ya existe un atributo con ese nombre.'),
        findsOneWidget,
      );

      // Cambiar a nombre válido y probar validación de valores duplicados/vacíos
      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre del atributo'),
        'Material',
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor sugerido'),
        '   ',
      );
      await tester.tap(find.text('Agregar valor'));
      await tester.pumpAndSettle();
      expect(find.text('Ingresa un valor válido.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor sugerido'),
        'Algodón',
      );
      await tester.tap(find.text('Agregar valor'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor sugerido'),
        'algodón',
      );
      await tester.tap(find.text('Agregar valor'));
      await tester.pumpAndSettle();
      expect(find.text('Ese valor ya está agregado.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Valor sugerido'),
        'Poliéster',
      );
      await tester.tap(find.text('Agregar valor'));
      await tester.pumpAndSettle();

      // Quitar el chip 'Algodón'
      final algodonChip = find.widgetWithText(InputChip, 'Algodón');
      expect(algodonChip, findsOneWidget);
      await tester.tap(
        find.descendant(
          of: algodonChip,
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InputChip, 'Algodón'), findsNothing);

      await tester.ensureVisible(find.text('Agregar a la lista'));
      await tester.tap(find.text('Agregar a la lista'));
      await tester.pumpAndSettle();

      // Editar 'Color' para quitar 'Azul' y luego eliminar 'Color'
      await tester.tap(find.byTooltip('Editar atributo').first);
      await tester.pumpAndSettle();

      final azulChip = find.widgetWithText(InputChip, 'Azul');
      await tester.tap(
        find.descendant(
          of: azulChip,
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Actualizar atributo'));
      await tester.tap(find.text('Actualizar atributo'));
      await tester.pumpAndSettle();

      expect(find.text('Azul'), findsNothing);
      expect(find.text('Rojo'), findsOneWidget);

      await tester.tap(find.byTooltip('Eliminar atributo').first);
      await tester.pumpAndSettle();
      expect(find.text('Color'), findsNothing);

      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, hasLength(1));
      expect(result!.first.name, 'Material');
      expect(result!.first.values, ['Poliéster']);
    },
  );

  testWidgets(
    'AppSettingsScreen pide confirmacion antes de desactivar variantes de producto',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 8000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await registerSettingsDependencies(
        const AppSettingModel(
          id: 'Default',
          createdAt: 0,
          useProductVariants: true,
          variantAttributes: [
            VariantAttributeDefinition(name: 'Talla', values: ['S', 'M']),
          ],
        ),
      );

      await tester.pumpWidget(const MaterialApp(home: AppSettingsScreen()));
      await tester.pumpAndSettle();

      final switchFinder = find.widgetWithText(
        SwitchListTile,
        'Variantes de producto',
      );
      await tester.scrollUntilVisible(
        switchFinder,
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);

      // Intentar apagar: debe mostrar dialogo de confirmacion
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(find.text('Desactivar variantes de producto'), findsOneWidget);
      expect(
        find.textContaining('dejarán de agruparse en el POS y en las búsquedas'),
        findsOneWidget,
      );

      // Cancelar mantiene el switch encendido
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);

      // Volver a intentar y confirmar apaga el switch
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desactivar'));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
    },
  );

  testWidgets(
    'AppSettingsScreen ofrece configurar atributos sugeridos al activar variantes por primera vez',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 8000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await registerSettingsDependencies(
        const AppSettingModel(
          id: 'Default',
          createdAt: 0,
          useProductVariants: false,
          variantAttributes: [],
        ),
      );

      await tester.pumpWidget(const MaterialApp(home: AppSettingsScreen()));
      await tester.pumpAndSettle();

      final switchFinder = find.widgetWithText(
        SwitchListTile,
        'Variantes de producto',
      );
      await tester.scrollUntilVisible(
        switchFinder,
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);
      expect(find.text('Configurar atributos sugeridos'), findsNWidgets(2));
      expect(find.text('Configurar ahora'), findsOneWidget);

      await tester.tap(find.text('Configurar ahora'));
      await tester.pumpAndSettle();

      expect(find.byType(VariantAttributesEditorDialog), findsOneWidget);
    },
  );
}
