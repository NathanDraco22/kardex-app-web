import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/variants/variant_price_editor_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeVariantsProductsRepository extends ProductsRepository {
  _FakeVariantsProductsRepository({
    required List<ProductInDbInBranch> initial,
    this.failFirstLoad = false,
  })  : _variants = List<ProductInDbInBranch>.from(initial),
        super(ProductsDataSource.instance);

  final List<ProductInDbInBranch> _variants;
  bool failFirstLoad;
  int getVariantsCalls = 0;
  String? lastBranchId;
  BulkUpdateVariantPricesRequest? lastBulkRequest;

  @override
  Future<List<ProductInDbInBranch>> getProductVariants(
    String parentId, {
    String? branchId,
  }) async {
    getVariantsCalls++;
    lastBranchId = branchId;
    if (failFirstLoad) {
      failFirstLoad = false;
      throw Exception('Error de red simulado');
    }
    return List<ProductInDbInBranch>.unmodifiable(_variants);
  }

  @override
  Future<List<ProductInDbInBranch>> bulkUpdateVariantPrices(
    String parentId,
    BulkUpdateVariantPricesRequest request,
  ) async {
    lastBulkRequest = request;
    final updated = <ProductInDbInBranch>[];
    for (final v in _variants) {
      if (request.onlyVariantIds != null &&
          !request.onlyVariantIds!.contains(v.id)) {
        continue;
      }
      if (request.salePrice1 != null) {
        v.saleProfile.salePrice = request.salePrice1!;
      }
      if (request.salePrice2 != null) {
        v.saleProfile.salePrice2 = request.salePrice2!;
      }
      if (request.salePrice3 != null) {
        v.saleProfile.salePrice3 = request.salePrice3!;
      }
      if (request.salePrice4 != null) {
        v.saleProfile.salePrice4 = request.salePrice4!;
      }
      if (request.salePrice5 != null) {
        v.saleProfile.salePrice5 = request.salePrice5!;
      }
      if (request.salePrice6 != null) {
        v.saleProfile.salePrice6 = request.salePrice6!;
      }
      updated.add(v);
    }
    return List<ProductInDbInBranch>.unmodifiable(updated);
  }
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  _FakeAppSettingsRepository(this._settings);

  final AppSettingModel _settings;

  @override
  AppSettingModel get currentAppSettings => _settings;

  @override
  Future<AppSettingModel> getCurrentAppSettings() async => _settings;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProductInDbInBranch _makeParent() {
  final now = DateTime(2026, 12, 1);
  return ProductInDbInBranch(
    id: 'parent-1',
    name: 'Camiseta Básica',
    code: 'CAM',
    unitName: 'Unidad',
    categoryName: 'Ropa',
    tags: const [],
    hasIva: true,
    isVariantParent: true,
    variantAxes: const ['Talla', 'Color'],
    createdAt: now,
    account: ProductAccountInDb(
      productId: 'parent-1',
      branchId: 'branch-1',
      currentStock: 0,
      averageCost: 500,
      lastCost: 500,
      maximumCost: 500,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'branch-1',
      productId: 'parent-1',
      salePrice: 1500,
      salePrice2: 0,
      salePrice3: 0,
      salePrice4: 0,
    ),
  );
}

ProductInDbInBranch _makeVariant({
  required String id,
  required String code,
  required Map<String, String> attributes,
  required int stock,
  required int salePrice,
  int salePrice2 = 0,
  int salePrice3 = 0,
  int salePrice4 = 0,
  int salePrice5 = 0,
  int salePrice6 = 0,
  int averageCost = 500,
}) {
  final now = DateTime(2026, 12, 1);
  return ProductInDbInBranch(
    id: id,
    name: 'Camiseta Básica - ${attributes.values.join(' / ')}',
    code: code,
    unitName: 'Unidad',
    categoryName: 'Ropa',
    tags: const [],
    hasIva: true,
    parentId: 'parent-1',
    variantAttributes: attributes,
    createdAt: now,
    account: ProductAccountInDb(
      productId: id,
      branchId: 'branch-1',
      currentStock: stock,
      averageCost: averageCost,
      lastCost: averageCost,
      maximumCost: averageCost,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'branch-1',
      productId: id,
      salePrice: salePrice,
      salePrice2: salePrice2,
      salePrice3: salePrice3,
      salePrice4: salePrice4,
      salePrice5: salePrice5,
      salePrice6: salePrice6,
    ),
  );
}

List<ProductInDbInBranch> _sampleVariants() => [
      _makeVariant(
        id: 'v1',
        code: 'CAM-M-ROJO',
        attributes: const {'Talla': 'M', 'Color': 'Rojo'},
        stock: 10,
        salePrice: 1500,
        averageCost: 500,
      ),
      _makeVariant(
        id: 'v2',
        code: 'CAM-M-AZUL',
        attributes: const {'Talla': 'M', 'Color': 'Azul'},
        stock: 8,
        salePrice: 1500,
        averageCost: 600,
      ),
      _makeVariant(
        id: 'v3',
        code: 'CAM-L-ROJO',
        attributes: const {'Talla': 'L', 'Color': 'Rojo'},
        stock: 4,
        salePrice: 1800,
        averageCost: 700,
      ),
    ];

Widget _wrapDialog(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: child,
    ),
  );
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  group('VariantPriceEditorDialog', () {
    testWidgets(
      'carga variantes y aplica precio único a todas (onlyVariantIds == null, vacíos como null)',
      (tester) async {
        final repo = _FakeVariantsProductsRepository(initial: _sampleVariants());
        List<ProductInDbInBranch>? dialogResult;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    dialogResult = await showVariantPriceEditor(
                      context,
                      _makeParent(),
                      productsRepository: repo,
                      branchId: 'branch-1',
                    );
                  },
                  child: const Text('Abrir editor'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Abrir editor'));
        await tester.pumpAndSettle();

        expect(repo.getVariantsCalls, 1);
        expect(repo.lastBranchId, 'branch-1');
        expect(find.text('Todas las variantes (3)'), findsOneWidget);
        expect(find.text('Aplicando a 3 de 3 variantes'), findsOneWidget);
        expect(find.text('Precio 1'), findsOneWidget);
        expect(find.text('Precio 4'), findsOneWidget);
        expect(find.text('Precio 5'), findsNothing);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Precio 1'),
          '24.50',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Precio 3'),
          '20.00',
        );

        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();

        expect(repo.lastBulkRequest, isNotNull);
        expect(repo.lastBulkRequest!.branchId, 'branch-1');
        expect(repo.lastBulkRequest!.onlyVariantIds, isNull);
        expect(repo.lastBulkRequest!.salePrice1, 2450);
        expect(repo.lastBulkRequest!.salePrice2, isNull);
        expect(repo.lastBulkRequest!.salePrice3, 2000);
        expect(repo.lastBulkRequest!.salePrice4, isNull);
        expect(repo.lastBulkRequest!.salePrice5, isNull);
        expect(repo.lastBulkRequest!.salePrice6, isNull);

        expect(dialogResult, isNotNull);
        expect(dialogResult!.length, 3);
        expect(dialogResult!.first.saleProfile.salePrice, 2450);
      },
    );

    testWidgets(
      'selección por chip de eje (Talla: M) envía solo los onlyVariantIds correspondientes',
      (tester) async {
        final repo = _FakeVariantsProductsRepository(initial: _sampleVariants());

        await tester.pumpWidget(
          _wrapDialog(
            VariantPriceEditorDialog(
              parentProduct: _makeParent(),
              productsRepository: repo,
              branchId: 'branch-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Por eje / selección'));
        await tester.pumpAndSettle();

        expect(find.text('Aplicando a 0 de 3 variantes'), findsOneWidget);

        await tester.tap(find.widgetWithText(FilterChip, 'Talla: M'));
        await tester.pumpAndSettle();

        expect(find.text('Aplicando a 2 de 3 variantes'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Precio 1'),
          '19.99',
        );

        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();

        expect(repo.lastBulkRequest, isNotNull);
        expect(repo.lastBulkRequest!.onlyVariantIds, unorderedEquals(['v1', 'v2']));
        expect(repo.lastBulkRequest!.salePrice1, 1999);
        expect(repo.lastBulkRequest!.salePrice2, isNull);
      },
    );

    testWidgets(
      'validaciones: no permite guardar sin al menos un precio válido o sin variantes seleccionadas',
      (tester) async {
        final repo = _FakeVariantsProductsRepository(initial: _sampleVariants());

        await tester.pumpWidget(
          _wrapDialog(
            VariantPriceEditorDialog(
              parentProduct: _makeParent(),
              productsRepository: repo,
              branchId: 'branch-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Sin precios ingresados
        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();
        expect(
          find.text('Ingresa al menos un precio válido mayor a 0.'),
          findsOneWidget,
        );
        expect(repo.lastBulkRequest, isNull);

        // Precio 0 inválido
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Precio 1'),
          '0',
        );
        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();
        expect(find.text('Monto inválido'), findsOneWidget);
        expect(repo.lastBulkRequest, isNull);

        // En modo selección sin variantes seleccionadas
        await tester.tap(find.text('Por eje / selección'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Precio 1'),
          '15.00',
        );
        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();
        expect(find.text('Selecciona al menos una variante.'), findsOneWidget);
        expect(repo.lastBulkRequest, isNull);
      },
    );

    testWidgets(
      'soporta 4 niveles cuando useExtraPrices == false y 6 niveles cuando useExtraPrices == true',
      (tester) async {
        // Caso 1: useExtraPrices == false -> 4 niveles
        final settings4 = AppSettingsCubit(
          _FakeAppSettingsRepository(
            AppSettingModel.fromJson({
              'id': 'Default',
              'createdAt': 1000,
              'useExtraPrices': false,
            }),
          ),
        );
        await settings4.loadSettings();
        getIt.registerSingleton<AppSettingsCubit>(settings4);

        final repo4 = _FakeVariantsProductsRepository(initial: _sampleVariants());
        await tester.pumpWidget(
          _wrapDialog(
            VariantPriceEditorDialog(
              key: const ValueKey('dialog-4'),
              parentProduct: _makeParent(),
              productsRepository: repo4,
              branchId: 'branch-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Precio 4'), findsOneWidget);
        expect(find.text('Precio 5'), findsNothing);
        expect(find.text('Precio 6'), findsNothing);

        // Caso 2: useExtraPrices == true -> 6 niveles
        await getIt.reset();
        final settings6 = AppSettingsCubit(
          _FakeAppSettingsRepository(
            AppSettingModel.fromJson({
              'id': 'Default',
              'createdAt': 1000,
              'useExtraPrices': true,
            }),
          ),
        );
        await settings6.loadSettings();
        getIt.registerSingleton<AppSettingsCubit>(settings6);

        final repo6 = _FakeVariantsProductsRepository(initial: _sampleVariants());
        await tester.pumpWidget(
          _wrapDialog(
            VariantPriceEditorDialog(
              key: const ValueKey('dialog-6'),
              parentProduct: _makeParent(),
              productsRepository: repo6,
              branchId: 'branch-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Precio 4'), findsOneWidget);
        expect(find.text('Precio 5'), findsOneWidget);
        expect(find.text('Precio 6'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Precio 5'),
          '12.50',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Precio 6'),
          '11.00',
        );
        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();

        expect(repo6.lastBulkRequest, isNotNull);
        expect(repo6.lastBulkRequest!.salePrice5, 1250);
        expect(repo6.lastBulkRequest!.salePrice6, 1100);
      },
    );

    testWidgets(
      'maneja error de carga con botón Reintentar y estado vacío deshabilita guardar',
      (tester) async {
        final repo = _FakeVariantsProductsRepository(
          initial: const [],
          failFirstLoad: true,
        );

        await tester.pumpWidget(
          _wrapDialog(
            VariantPriceEditorDialog(
              parentProduct: _makeParent(),
              productsRepository: repo,
              branchId: 'branch-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Reintentar'), findsOneWidget);

        await tester.tap(find.text('Reintentar'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Este producto no tiene variantes registradas en esta sucursal.',
          ),
          findsOneWidget,
        );
        final saveButton = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Guardar precios'),
        );
        expect(saveButton.onPressed, isNull);
      },
    );

    testWidgets(
      'precarga todos los niveles compartidos en Precio 1..4 y Precio 1..6 con useExtraPrices',
      (tester) async {
        final sharedVariants = [
          _makeVariant(
            id: 'v1',
            code: 'CAM-M-ROJO',
            attributes: const {'Talla': 'M', 'Color': 'Rojo'},
            stock: 10,
            salePrice: 1500,
            salePrice2: 1400,
            salePrice3: 1300,
            salePrice4: 1200,
            salePrice5: 1100,
            salePrice6: 1000,
          ),
          _makeVariant(
            id: 'v2',
            code: 'CAM-L-AZUL',
            attributes: const {'Talla': 'L', 'Color': 'Azul'},
            stock: 5,
            salePrice: 1500,
            salePrice2: 1400,
            salePrice3: 1300,
            salePrice4: 1200,
            salePrice5: 1100,
            salePrice6: 1000,
          ),
        ];

        final settings6 = AppSettingsCubit(
          _FakeAppSettingsRepository(
            AppSettingModel.fromJson({
              'id': 'Default',
              'createdAt': 1000,
              'useExtraPrices': true,
            }),
          ),
        );
        await settings6.loadSettings();
        getIt.registerSingleton<AppSettingsCubit>(settings6);

        final repo = _FakeVariantsProductsRepository(initial: sharedVariants);
        await tester.pumpWidget(
          _wrapDialog(
            VariantPriceEditorDialog(
              parentProduct: _makeParent(),
              productsRepository: repo,
              branchId: 'branch-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        String fieldText(String label) {
          final field = tester.widget<TextFormField>(
            find.widgetWithText(TextFormField, label),
          );
          return field.controller!.text;
        }

        expect(fieldText('Precio 1'), '15.00');
        expect(fieldText('Precio 2'), '14.00');
        expect(fieldText('Precio 3'), '13.00');
        expect(fieldText('Precio 4'), '12.00');
        expect(fieldText('Precio 5'), '11.00');
        expect(fieldText('Precio 6'), '10.00');

        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();

        expect(repo.lastBulkRequest, isNotNull);
        expect(repo.lastBulkRequest!.salePrice1, 1500);
        expect(repo.lastBulkRequest!.salePrice2, 1400);
        expect(repo.lastBulkRequest!.salePrice3, 1300);
        expect(repo.lastBulkRequest!.salePrice4, 1200);
        expect(repo.lastBulkRequest!.salePrice5, 1100);
        expect(repo.lastBulkRequest!.salePrice6, 1000);
      },
    );

    testWidgets(
      'deja vacío el nivel con precios distintos mostrando el rango y lo envía como null si no se edita',
      (tester) async {
        final mixedVariants = [
          _makeVariant(
            id: 'v1',
            code: 'CAM-M-ROJO',
            attributes: const {'Talla': 'M', 'Color': 'Rojo'},
            stock: 10,
            salePrice: 1500,
            salePrice2: 10000,
            salePrice3: 0,
            salePrice4: 900,
          ),
          _makeVariant(
            id: 'v2',
            code: 'CAM-M-AZUL',
            attributes: const {'Talla': 'M', 'Color': 'Azul'},
            stock: 8,
            salePrice: 1500,
            salePrice2: 12000,
            salePrice3: 0,
            salePrice4: 900,
          ),
        ];

        final repo = _FakeVariantsProductsRepository(initial: mixedVariants);
        await tester.pumpWidget(
          _wrapDialog(
            VariantPriceEditorDialog(
              parentProduct: _makeParent(),
              productsRepository: repo,
              branchId: 'branch-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final p1Field = tester.widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Precio 1'),
        );
        final p2Field = tester.widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Precio 2'),
        );
        final p3Field = tester.widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Precio 3'),
        );
        final p4Field = tester.widget<TextFormField>(
          find.widgetWithText(TextFormField, 'Precio 4'),
        );

        expect(p1Field.controller!.text, '15.00');
        expect(p2Field.controller!.text, isEmpty);
        expect(p3Field.controller!.text, isEmpty);
        expect(p4Field.controller!.text, '9.00');

        final expectedRange =
            'Varía: ${NumberFormatter.convertToMoneyLike(10000)} – ${NumberFormatter.convertToMoneyLike(12000)}';
        expect(find.text(expectedRange), findsOneWidget);
        expect(find.text('Sin definir'), findsOneWidget);

        await tester.tap(find.text('Guardar precios'));
        await tester.pumpAndSettle();

        expect(repo.lastBulkRequest, isNotNull);
        expect(repo.lastBulkRequest!.salePrice1, 1500);
        expect(repo.lastBulkRequest!.salePrice2, isNull);
        expect(repo.lastBulkRequest!.salePrice3, isNull);
        expect(repo.lastBulkRequest!.salePrice4, 900);
      },
    );
  });
}
