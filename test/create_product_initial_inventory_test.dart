import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_list/cubit/write_product_cubit.dart';
import 'package:kardex_app_front/src/modules/product_catalog/product_list/dialogs/create_product_dialog.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingProductsRepository implements ProductsRepository {
  CreateProductWithData? lastCreatedWithData;
  CreateProduct? lastCreatedNew;

  ProductInDbInBranch _dummyBranchProduct(CreateProduct base) {
    final now = DateTime(2026, 12, 13);
    return ProductInDbInBranch(
      id: 'prod-1',
      name: base.name,
      unitName: base.unitName,
      brandName: base.brandName,
      code: base.code,
      altCode: base.altCode,
      name2: base.name2,
      categoryName: base.categoryName,
      tags: base.tags,
      hasIva: base.hasIva,
      createdAt: now,
      account: ProductAccountInDb(
        productId: 'prod-1',
        branchId: 'branch-1',
        currentStock: 0,
        promiseStock: 0,
        averageCost: 0,
        lastCost: 0,
        maximumCost: 0,
        createdAt: now,
      ),
      saleProfile: ProductSaleProfileInDb(
        branchId: 'branch-1',
        productId: 'prod-1',
        salePrice: 0,
        salePrice2: 0,
        salePrice3: 0,
        salePrice4: 0,
        discounts: const [],
        updatedAt: now,
      ),
    );
  }

  @override
  Future<ProductInDbInBranch> createProductWithData(CreateProductWithData data) async {
    lastCreatedWithData = data;
    return _dummyBranchProduct(data.createProduct);
  }

  @override
  Future<ProductInDb> createProduct(CreateProduct createProduct) async {
    lastCreatedNew = createProduct;
    return _dummyBranchProduct(createProduct);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUnitsRepository implements UnitsRepository {
  @override
  List<UnitInDb> get units => [
    UnitInDb(id: 'u1', name: 'Unidad', createdAt: DateTime(2026)),
  ];

  @override
  Future<List<UnitInDb>> getAllUnits() async => units;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  _FakeAppSettingsRepository(this._settings);
  final AppSettingModel _settings;

  @override
  AppSettingModel? get currentAppSettings => _settings;

  @override
  Future<AppSettingModel> getCurrentAppSettings() async => _settings;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Authenticated _buildAuthenticated() {
  final branch = BranchInDb(
    id: 'branch-1',
    name: 'Sucursal Central',
    idCard: 'J031',
    address: 'Managua',
    email: 'b@test.com',
    phone: '8888',
    createdAt: DateTime(2026),
  );
  return Authenticated(
    LoginResponse(
      accessToken: 'token',
      user: UserInDbWithRole(
        id: 'u1',
        username: 'admin',
        password: '',
        role: 'Admin',
        branches: const ['branch-1'],
        createdAt: DateTime(2026),
        userRole: UserRole(name: 'Admin', access: const []),
      ),
    ),
    branch,
    [branch],
    Servin(
      name: 'Test Servin',
      nickname: 'test',
      url: 'https://example.com',
      isActive: true,
      isUsingExpirationDate: true,
    ),
  );
}

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit() : super(_buildAuthenticated());

  @override
  String get currentBranchId => 'branch-1';

  @override
  String get currentBranchName => 'Sucursal Central';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  Future<void> pumpDialog(
    WidgetTester tester, {
    required _RecordingProductsRepository productsRepo,
    bool useProductVariants = true,
  }) async {
    await getIt.reset();
    getIt.registerSingleton<AuthCubit>(_FakeAuthCubit());
    final settingsCubit = AppSettingsCubit(
      _FakeAppSettingsRepository(
        AppSettingModel.fromJson({
          'id': 'Default',
          'createdAt': 1000,
          'useProductVariants': useProductVariants,
        }),
      ),
    );
    await settingsCubit.loadSettings();

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (ctx, _) => Scaffold(
            body: TextButton(
              onPressed: () => ctx.push('/form'),
              child: const Text('Abrir'),
            ),
          ),
        ),
        GoRoute(
          path: '/form',
          builder: (_, _) => const Scaffold(body: CreateProductDialog()),
        ),
      ],
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<UnitsRepository>.value(value: _FakeUnitsRepository()),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AppSettingsCubit>.value(value: settingsCubit),
            BlocProvider<WriteProductCubit>(
              create: (_) => WriteProductCubit(productsRepo),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> selectUnidad(WidgetTester tester) async {
    final field = find.byType(UnitSelectorField);
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unidad').last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'shows Cantidad, Precio Venta and Costo for simple ProductType.item and sends createProductWithData when filled',
    (tester) async {
      final repo = _RecordingProductsRepository();
      await pumpDialog(tester, productsRepo: repo);

      expect(find.byKey(const ValueKey('product_initial_quantity')), findsOneWidget);
      expect(find.byKey(const ValueKey('service_initial_price')), findsOneWidget);
      expect(find.byKey(const ValueKey('service_initial_cost')), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('product_name')), 'Camisa');
      await tester.enterText(find.byKey(const ValueKey('product_brand')), 'Generica');
      await selectUnidad(tester);
      await tester.enterText(find.byKey(const ValueKey('product_initial_quantity')), '5');
      await tester.enterText(find.byKey(const ValueKey('service_initial_price')), '12.50');
      await tester.enterText(find.byKey(const ValueKey('service_initial_cost')), '7.25');

      final submitBtn = find.text('Agregar Producto').last;
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(repo.lastCreatedWithData, isNotNull);
      expect(repo.lastCreatedNew, isNull);
      expect(repo.lastCreatedWithData!.branchId, 'branch-1');
      expect(repo.lastCreatedWithData!.inventoryInfo.quantity, 5);
      expect(repo.lastCreatedWithData!.inventoryInfo.price, 1250);
      expect(repo.lastCreatedWithData!.inventoryInfo.cost, 725);
    },
  );

  testWidgets(
    'hides simple initial inventory card when variants toggle is enabled',
    (tester) async {
      final repo = _RecordingProductsRepository();
      await pumpDialog(tester, productsRepo: repo, useProductVariants: true);

      expect(find.byKey(const ValueKey('product_initial_quantity')), findsOneWidget);

      final toggle = find.byKey(const ValueKey('product_has_variants_toggle'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('product_initial_quantity')), findsNothing);
    },
  );

  testWidgets(
    'calls createNewProduct when initial quantity, price and cost are left empty/zero',
    (tester) async {
      final repo = _RecordingProductsRepository();
      await pumpDialog(tester, productsRepo: repo);

      await tester.enterText(find.byKey(const ValueKey('product_name')), 'Gorra');
      await tester.enterText(find.byKey(const ValueKey('product_brand')), 'Generica');
      await selectUnidad(tester);

      final submitBtn = find.text('Agregar Producto').last;
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(repo.lastCreatedNew, isNotNull);
      expect(repo.lastCreatedWithData, isNull);
    },
  );
}
