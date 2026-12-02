import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/widgets/dialogs/product_in_branch_info_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAppSettingsRepository implements AppSettingsRepository {
  _FakeAppSettingsRepository(this.settings);

  final AppSettingModel settings;

  @override
  AppSettingModel? get currentAppSettings => settings;

  @override
  Future<AppSettingModel> getCurrentAppSettings() async => settings;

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

ProductInDbInBranch _buildProduct() {
  final now = DateTime(2026, 12, 2);
  return ProductInDbInBranch(
    id: 'p1',
    name: 'Producto',
    unitName: 'UND',
    categoryName: 'General',
    tags: const [],
    hasIva: false,
    extraUnits: const [],
    defaultUnitIndex: 0,
    wholesaleUnitIndex: 0,
    priceUnitFactor: 1,
    priceConditions: const [],
    createdAt: now,
    account: ProductAccountInDb(
      branchId: 'b1',
      productId: 'p1',
      currentStock: 100,
      averageCost: 500,
      lastCost: 500,
      maximumCost: 500,
      promiseStock: 0,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: 'p1',
      salePrice: 1000,
      salePrice2: 900,
      salePrice3: 800,
      salePrice4: 700,
      salePrice5: 600,
      salePrice6: 500,
      discounts: const [],
    ),
  );
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('muestra seis precios en dos filas con etiquetas personalizadas',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final labels = PriceLabelsSettings.defaults.copyWith(
      price5: 'Mayoreo',
      price6: 'Especial',
    );
    final settings = AppSettingModel.defaults.copyWith(
      useExtraPrices: true,
      priceLabels: labels,
    );
    final cubit = AppSettingsCubit(_FakeAppSettingsRepository(settings));
    getIt.registerSingleton<AppSettingsCubit>(cubit);
    cubit.emit(AppSettingsLoaded(settings));
    getIt.registerSingleton<AuthCubit>(
      AuthCubit(
        authRepository: _FakeAuthRepository(),
        branchesRepository: _FakeBranchesRepository(),
        servinRepository: _FakeServinRepository(),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ProductInBranchInfoDialog(product: _buildProduct()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Precio 1'), findsOneWidget);
    expect(find.text('Precio 4'), findsOneWidget);
    expect(find.text('Mayoreo'), findsOneWidget);
    expect(find.text('Especial'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
