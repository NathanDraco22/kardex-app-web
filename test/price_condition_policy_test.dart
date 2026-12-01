import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/src/modules/commercial/client_invoices/view_controller.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/view_controller.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_business/kardex_business.dart';

class _FakeAppSettingsRepository implements AppSettingsRepository {
  _FakeAppSettingsRepository(this.settings);

  AppSettingModel settings;

  @override
  AppSettingModel? get currentAppSettings => settings;

  @override
  void clearCurrentAppSettings() {}

  @override
  Future<AppSettingModel> getCurrentAppSettings() async => settings;

  @override
  Future<AppSettingModel> updateAppSettings(
    String appSettingId,
    UpdateAppSetting body,
  ) async =>
      settings;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void _registerSettings({
  bool usePriceConditions = true,
  bool useClientPreferredPrices = true,
}) {
  final repository = _FakeAppSettingsRepository(
    AppSettingModel(
      id: 'test',
      createdAt: 0,
      usePriceConditions: usePriceConditions,
      useClientPreferredPrices: useClientPreferredPrices,
    ),
  );
  final cubit = AppSettingsCubit(repository);
  cubit.emit(AppSettingsLoaded(repository.settings));
  getIt.registerSingleton<AppSettingsCubit>(cubit);
  addTearDown(() async {
    await cubit.close();
    await getIt.reset();
  });
}

ProductInDbInBranch _buildProduct({
  String id = 'p1',
  String unitName = 'UND',
  List<ExtraUnit> extraUnits = const [],
  int defaultUnitIndex = 0,
  int priceUnitFactor = 1,
  List<PriceCondition> priceConditions = const [],
  int salePrice = 1000,
  int salePrice2 = 850,
  int salePrice3 = 750,
  int salePrice4 = 650,
  int stock = 1000,
}) {
  final now = DateTime(2026, 12, 1);
  return ProductInDbInBranch(
    id: id,
    name: 'Producto $id',
    unitName: unitName,
    categoryName: 'General',
    tags: const [],
    hasIva: false,
    extraUnits: extraUnits,
    defaultUnitIndex: defaultUnitIndex,
    wholesaleUnitIndex: 0,
    priceUnitFactor: priceUnitFactor,
    priceConditions: priceConditions,
    createdAt: now,
    account: ProductAccountInDb(
      branchId: 'b1',
      productId: id,
      currentStock: stock,
      averageCost: 500,
      lastCost: 500,
      maximumCost: 500,
      promiseStock: 0,
      createdAt: now,
    ),
    saleProfile: ProductSaleProfileInDb(
      branchId: 'b1',
      productId: id,
      salePrice: salePrice,
      salePrice2: salePrice2,
      salePrice3: salePrice3,
      salePrice4: salePrice4,
      discounts: const [],
    ),
  );
}

ClientInDb _buildClient({
  required bool usePreferredPrice,
  required int defaultPriceLevel,
}) {
  return ClientInDb(
    id: 'c1',
    name: 'Cliente Prueba',
    phone: '88880000',
    address: 'Managua',
    isCreditActive: false,
    creditLimit: 0,
    isActive: true,
    usePreferredPrice: usePreferredPrice,
    defaultPriceLevel: defaultPriceLevel,
    createdAt: DateTime(2026, 12, 1),
  );
}

void main() {
  group('PriceCondition & AppSettingModel serialization', () {
    test('AppSettingModel defaults usePriceConditions to false', () {
      const defaults = AppSettingModel.defaults;
      expect(defaults.usePriceConditions, isFalse);

      final parsed = AppSettingModel.fromJson(const {});
      expect(parsed.usePriceConditions, isFalse);

      final updateJson = const UpdateAppSetting(usePriceConditions: true).toJson();
      expect(updateJson['usePriceConditions'], isTrue);
    });

    test('ProductInDb parses missing priceConditions as empty list and roundtrips', () {
      final now = DateTime(2026, 12, 1).millisecondsSinceEpoch;
      final legacyProduct = ProductInDb.fromJson({
        'id': 'p-legacy',
        'name': 'Legacy',
        'unitName': 'UND',
        'tags': <String>[],
        'hasIva': false,
        'createdAt': now,
      });
      expect(legacyProduct.priceConditions, isEmpty);

      final withConditions = ProductInDb.fromJson({
        'id': 'p-cond',
        'name': 'Con Condiciones',
        'unitName': 'UND',
        'tags': <String>[],
        'hasIva': false,
        'priceConditions': [
          {'minQuantity': 10, 'priceLevel': 2},
          {'minQuantity': 30, 'priceLevel': 3},
        ],
        'createdAt': now,
      });
      expect(withConditions.priceConditions, hasLength(2));
      expect(withConditions.priceConditions.first.minQuantity, 10.0);
      expect(withConditions.priceConditions.last.priceLevel, 3);
      expect(withConditions.toJson()['priceConditions'], hasLength(2));
    });
  });

  group('PriceConditionPolicy', () {
    test('returns null when disabled', () {
      const policy = PriceConditionPolicy(enabled: false);
      final product = _buildProduct(
        priceConditions: const [PriceCondition(minQuantity: 10, priceLevel: 2)],
      );

      expect(policy.resolve(product: product, baseQuantity: 50), isNull);
    });

    test('selects highest reached tier and falls back when quantity drops', () {
      const policy = PriceConditionPolicy(enabled: true);
      final product = _buildProduct(
        priceConditions: const [
          PriceCondition(minQuantity: 30, priceLevel: 3),
          PriceCondition(minQuantity: 10, priceLevel: 2),
        ],
      );

      final below = policy.resolve(product: product, baseQuantity: 9)!;
      expect(below.didApplyCondition, isFalse);
      expect(below.priceLevel, 1);
      expect(below.priceInCents, 1000);

      final tier1 = policy.resolve(product: product, baseQuantity: 10)!;
      expect(tier1.didApplyCondition, isTrue);
      expect(tier1.priceLevel, 2);
      expect(tier1.priceInCents, 850);

      final tier2 = policy.resolve(product: product, baseQuantity: 35)!;
      expect(tier2.didApplyCondition, isTrue);
      expect(tier2.priceLevel, 3);
      expect(tier2.priceInCents, 750);
    });

    test('evaluates thresholds relative to defaultUnitFactor across base and superior units', () {
      const policy = PriceConditionPolicy(enabled: true);
      // Escala Libra: base "1/4 Libra" (1), extra 0: "Libra" (4), extra 1: "Arroba" (100)
      final product = _buildProduct(
        unitName: '1/4 Libra',
        extraUnits: const [
          ExtraUnit(name: 'Libra', conversionFactor: 4),
          ExtraUnit(name: 'Arroba', conversionFactor: 100),
        ],
        defaultUnitIndex: 1,
        priceConditions: const [
          PriceCondition(minQuantity: 30, priceLevel: 2),
        ],
      );

      // 29.75 libras = 119 cuartos -> aún no alcanza 30 libras (120 cuartos)
      final justBelow = policy.resolve(product: product, baseQuantity: 119)!;
      expect(justBelow.didApplyCondition, isFalse);
      expect(justBelow.priceLevel, 1);

      // 30 libras = 120 cuartos -> alcanza
      final exact = policy.resolve(product: product, baseQuantity: 120)!;
      expect(exact.didApplyCondition, isTrue);
      expect(exact.priceLevel, 2);

      // 2 Arrobas = 200 cuartos (50 libras) -> alcanza
      final superior = policy.resolve(product: product, baseQuantity: 200)!;
      expect(superior.didApplyCondition, isTrue);
      expect(superior.priceLevel, 2);
    });

    test('skips tier whose branch price is zero and uses lower valid tier', () {
      const policy = PriceConditionPolicy(enabled: true);
      final product = _buildProduct(
        salePrice: 1000,
        salePrice2: 850,
        salePrice3: 0,
        priceConditions: const [
          PriceCondition(minQuantity: 10, priceLevel: 2),
          PriceCondition(minQuantity: 30, priceLevel: 3),
        ],
      );

      final resolved = policy.resolve(product: product, baseQuantity: 40)!;
      expect(resolved.didApplyCondition, isTrue);
      expect(resolved.priceLevel, 2);
      expect(resolved.priceInCents, 850);
    });
  });

  group('SalePriceResolver precedence', () {
    const resolver = SalePriceResolver(
      useClientPreferredPrices: true,
      usePriceConditions: true,
    );

    final product = _buildProduct(
      priceConditions: const [
        PriceCondition(minQuantity: 10, priceLevel: 2),
      ],
    );

    test('manual override takes highest precedence', () {
      final res = resolver.resolve(
        product: product,
        baseQuantity: 25,
        client: _buildClient(usePreferredPrice: true, defaultPriceLevel: 4),
        isManualOverride: true,
        currentPriceLevel: 0,
        currentPriceInCents: 999,
      );
      expect(res.source, SalePriceSource.manual);
      expect(res.priceLevel, 0);
      expect(res.priceInCents, 999);
    });

    test('client preferred price blocks price condition', () {
      final res = resolver.resolve(
        product: product,
        baseQuantity: 25,
        client: _buildClient(usePreferredPrice: true, defaultPriceLevel: 4),
      );
      expect(res.source, SalePriceSource.clientPreference);
      expect(res.priceLevel, 4);
      expect(res.priceInCents, 650);
      expect(res.appliedCondition, isNull);
    });

    test('client without preference allows price condition', () {
      final res = resolver.resolve(
        product: product,
        baseQuantity: 10,
        client: _buildClient(usePreferredPrice: false, defaultPriceLevel: 1),
      );
      expect(res.source, SalePriceSource.priceCondition);
      expect(res.priceLevel, 2);
      expect(res.priceInCents, 850);
      expect(res.appliedCondition?.minQuantity, 10);
    });
  });

  group('SaleTerminalViewController integration', () {
    test('updates price on quickAdd, increment, decrement and client switch', () {
      _registerSettings(usePriceConditions: true, useClientPreferredPrices: true);
      final controller = SaleTerminalViewController();
      final product = _buildProduct(
        priceConditions: const [
          PriceCondition(minQuantity: 3, priceLevel: 2),
        ],
      );

      final first = CommercialProductResult(product: product)..quantity = 1.0;
      controller.quickAddItem(first);
      expect(controller.items.single.selectedPriceLevel, 1);
      expect(controller.items.single.newPrice, 1000);

      controller.incrementItemQuantity(controller.items.single);
      expect(controller.items.single.quantity, 2.0);
      expect(controller.items.single.selectedPriceLevel, 1);

      controller.incrementItemQuantity(controller.items.single);
      expect(controller.items.single.quantity, 3.0);
      expect(controller.items.single.selectedPriceLevel, 2);
      expect(controller.items.single.newPrice, 850);

      // Al bajar cantidad por debajo del umbral, regresa a Precio 1
      controller.decrementItemQuantity(controller.items.single);
      expect(controller.items.single.quantity, 2.0);
      expect(controller.items.single.selectedPriceLevel, 1);
      expect(controller.items.single.newPrice, 1000);

      // Vuelve a subir a 3 -> Precio 2
      controller.incrementItemQuantity(controller.items.single);
      expect(controller.items.single.selectedPriceLevel, 2);
      expect(controller.items.single.newPrice, 850);

      // Cliente con precio preferencial prevalece sobre condición
      controller.selectedClient = _buildClient(
        usePreferredPrice: true,
        defaultPriceLevel: 4,
      );
      expect(controller.items.single.selectedPriceLevel, 4);
      expect(controller.items.single.newPrice, 650);

      // Al quitar cliente, vuelve a aplicar condición por cantidad (>= 3 -> Precio 2)
      controller.selectedClient = null;
      expect(controller.selectedPriceLevel, 1);
      expect(controller.items.single.selectedPriceLevel, 2);
      expect(controller.items.single.newPrice, 850);
    });

    test('#1: preserves explicit line price level and discount when disabled or no conditions', () {
      _registerSettings(usePriceConditions: false, useClientPreferredPrices: true);
      final controller = SaleTerminalViewController();
      addTearDown(controller.dispose);
      final product = _buildProduct();

      final item = CommercialProductResult(product: product, defaultPriceLevel: 3)
        ..quantity = 1.0
        ..isManualPriceOverride = true
        ..applyPredefinedDiscount(
          Discount(name: 'Promo', percentValue: 10, isActive: true),
        );
      controller.addItem(item);

      controller.incrementItemQuantity(controller.items.single);
      expect(controller.items.single.quantity, 2.0);
      expect(controller.items.single.selectedPriceLevel, 3);
      expect(controller.items.single.newPrice, 750);
      expect(controller.items.single.discountPercent, 10);
    });

    test('#2 & #3 & #7: client switch restores base level on clear, protects manual price, and falls back on zero price', () {
      _registerSettings(usePriceConditions: true, useClientPreferredPrices: true);
      final controller = SaleTerminalViewController();
      addTearDown(controller.dispose);

      final plainProduct = _buildProduct(id: 'plain', salePrice3: 0);
      final condProduct = _buildProduct(
        id: 'cond',
        priceConditions: const [PriceCondition(minQuantity: 2, priceLevel: 2)],
      );
      final manualProduct = _buildProduct(id: 'manual');

      controller.addItem(CommercialProductResult(product: plainProduct)..quantity = 1);
      controller.addItem(CommercialProductResult(product: condProduct)..quantity = 2);
      controller.addItem(
        CommercialProductResult(product: manualProduct)
          ..quantity = 1
          ..selectedPriceLevel = 0
          ..newPrice = 777
          ..isManualPriceOverride = true,
      );

      // Cliente con preferencia Nivel 3 (plainProduct tiene salePrice3 = 0 -> fallback a Precio 1)
      controller.selectedClient = _buildClient(
        usePreferredPrice: true,
        defaultPriceLevel: 3,
      );
      expect(controller.selectedPriceLevel, 3);
      expect(controller.items[0].selectedPriceLevel, 1);
      expect(controller.items[0].newPrice, 1000);
      expect(controller.items[1].selectedPriceLevel, 3);
      expect(controller.items[1].newPrice, 750);
      // Línea manual (nivel 0) intacta
      expect(controller.items[2].selectedPriceLevel, 0);
      expect(controller.items[2].newPrice, 777);

      // Quitar cliente restaura _selectedPriceLevel a 1, plain vuelve a 1, cond aplica condición (2) y manual intacta
      controller.selectedClient = null;
      expect(controller.selectedPriceLevel, 1);
      expect(controller.items[0].selectedPriceLevel, 1);
      expect(controller.items[0].newPrice, 1000);
      expect(controller.items[1].selectedPriceLevel, 2);
      expect(controller.items[1].newPrice, 850);
      expect(controller.items[2].selectedPriceLevel, 0);
      expect(controller.items[2].newPrice, 777);
    });
  });

  group('Audit fixes (#1, #5, #7) in policies and ClientInvoiceViewController', () {
    test('#1: SalePriceResolver returns unchanged when disabled or no conditions', () {
      const disabledResolver = SalePriceResolver(
        useClientPreferredPrices: true,
        usePriceConditions: false,
      );
      final product = _buildProduct(
        priceConditions: const [PriceCondition(minQuantity: 2, priceLevel: 2)],
      );
      final res = disabledResolver.resolve(
        product: product,
        baseQuantity: 5,
        currentPriceLevel: 3,
        currentPriceInCents: 750,
      );
      expect(res.source, SalePriceSource.unchanged);
      expect(res.shouldApply, isFalse);
      expect(res.priceLevel, 3);
      expect(res.priceInCents, 750);
    });

    test('#5: PriceConditionPolicy reports skippedZeroPriceCondition when highest reached tier is zero', () {
      const policy = PriceConditionPolicy(enabled: true);
      final product = _buildProduct(
        salePrice3: 0,
        priceConditions: const [PriceCondition(minQuantity: 5, priceLevel: 3)],
      );
      final res = policy.resolve(product: product, baseQuantity: 5)!;
      expect(res.didApplyCondition, isFalse);
      expect(res.priceLevel, 1);
      expect(res.skippedZeroPriceCondition?.priceLevel, 3);
    });

    test('#2, #3, #7: ClientInvoiceViewController protects manual price, restores base on null client and falls back on zero price', () {
      _registerSettings(usePriceConditions: true, useClientPreferredPrices: true);
      final controller = ClientInvoiceViewController();
      addTearDown(controller.dispose);

      final zeroTier3Product = _buildProduct(id: 'z3', salePrice3: 0);
      final manualProduct = _buildProduct(id: 'man');

      controller.addItem(CommercialProductResult(product: zeroTier3Product)..quantity = 1);
      controller.addItem(
        CommercialProductResult(product: manualProduct)
          ..quantity = 1
          ..selectedPriceLevel = 0
          ..newPrice = 555
          ..isManualPriceOverride = true,
      );

      controller.selectedClient = _buildClient(
        usePreferredPrice: true,
        defaultPriceLevel: 3,
      );
      expect(controller.selectedPriceLevel, 3);
      expect(controller.items[0].selectedPriceLevel, 1);
      expect(controller.items[0].newPrice, 1000);
      expect(controller.items[1].selectedPriceLevel, 0);
      expect(controller.items[1].newPrice, 555);

      controller.selectedClient = null;
      expect(controller.selectedPriceLevel, 1);
      expect(controller.items[0].selectedPriceLevel, 1);
      expect(controller.items[1].selectedPriceLevel, 0);
      expect(controller.items[1].newPrice, 555);
    });
  });
}
