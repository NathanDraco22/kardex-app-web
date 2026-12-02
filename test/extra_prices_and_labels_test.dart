import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

ProductInDbInBranch _buildProduct({
  List<PriceCondition> priceConditions = const [],
  int salePrice5 = 5000,
  int salePrice6 = 6000,
}) {
  final now = DateTime(2026, 12, 1);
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
    priceConditions: priceConditions,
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
      salePrice5: salePrice5,
      salePrice6: salePrice6,
      discounts: const [],
    ),
  );
}

ClientInDb _buildClient({required int level}) {
  return ClientInDb(
    id: 'c1',
    name: 'Cliente',
    phone: '88880000',
    address: 'Managua',
    isCreditActive: false,
    creditLimit: 0,
    isActive: true,
    usePreferredPrice: true,
    defaultPriceLevel: level,
    createdAt: DateTime(2026, 12, 1),
  );
}

void main() {
  group('PriceLabelsSettings', () {
    test('expone defaults y labelFor', () {
      const labels = PriceLabelsSettings.defaults;

      expect(labels.price1, 'Precio 1');
      expect(labels.price6, 'Precio 6');
      expect(labels.labelFor(1), 'Precio 1');
      expect(labels.labelFor(5), 'Precio 5');
      expect(labels.labelFor(7), 'Precio 7');
    });

    test('normaliza vacíos, recorta espacios y trunca a 8', () {
      expect(PriceLabelsSettings.normalizeValue('   ', 2), 'Precio 2');
      expect(PriceLabelsSettings.normalizeValue(' Público ', 1), 'Público');
      expect(
        PriceLabelsSettings.normalizeValue('Etiqueta larga', 1),
        'Etiqueta',
      );
      expect(
        PriceLabelsSettings.normalizeValue('12345678', 1),
        '12345678',
      );
    });

    test('fromJson corrige valores corruptos y toJson conserva los seis', () {
      final labels = PriceLabelsSettings.fromJson({
        'price1': '',
        'price2': 'Mayoreo',
        'price5': 'Demasiado largo',
      });

      expect(labels.price1, 'Precio 1');
      expect(labels.price3, 'Precio 3');
      expect(labels.price5, 'Demasiad');
      expect(labels.toJson(), {
        'price1': 'Precio 1',
        'price2': 'Mayoreo',
        'price3': 'Precio 3',
        'price4': 'Precio 4',
        'price5': 'Demasiad',
        'price6': 'Precio 6',
      });
    });

    test('copyWith y equality', () {
      const labels = PriceLabelsSettings.defaults;
      final changed = labels.copyWith(price1: 'Público', price6: 'Especial');

      expect(changed.price1, 'Público');
      expect(changed.price6, 'Especial');
      expect(changed == labels, isFalse);
      expect(labels.copyWith(price1: 'Precio 1') == labels, isTrue);
    });
  });

  group('AppSettingModel y UpdateAppSetting', () {
    test('defaults de precios extra y etiquetas', () {
      const settings = AppSettingModel.defaults;

      expect(settings.useExtraPrices, isFalse);
      expect(settings.priceLabels, PriceLabelsSettings.defaults);
      expect(const AppSettingsPolicy().maxPriceLevel, 4);
      expect(const AppSettingsPolicy().activePriceLevels, [1, 2, 3, 4]);
    });

    test('fromJson parsea priceLabels parcial y useExtraPrices', () {
      final settings = AppSettingModel.fromJson({
        'id': 'Default',
        'createdAt': 0,
        'useExtraPrices': true,
        'priceLabels': {'price1': 'Público', 'price5': 'Mayoreo'},
      });

      expect(settings.useExtraPrices, isTrue);
      expect(settings.priceLabels.price1, 'Público');
      expect(settings.priceLabels.price5, 'Mayoreo');
      expect(settings.priceLabels.price2, 'Precio 2');
    });

    test('UpdateAppSetting solo envía los campos definidos', () {
      expect(const UpdateAppSetting().toJson(), isEmpty);
      expect(
        const UpdateAppSetting(useExtraPrices: true).toJson(),
        {'useExtraPrices': true},
      );

      final labels = PriceLabelsSettings.defaults.copyWith(price1: 'Público');
      expect(
        UpdateAppSetting(priceLabels: labels).toJson()['priceLabels'],
        labels.toJson(),
      );
    });

    test('AppSettingsPolicy expone niveles y etiquetas', () {
      final policy = AppSettingsPolicy(
        AppSettingModel.defaults.copyWith(
          useExtraPrices: true,
          priceLabels: PriceLabelsSettings.defaults.copyWith(
            price5: 'Mayoreo',
          ),
        ),
      );

      expect(policy.useExtraPrices, isTrue);
      expect(policy.maxPriceLevel, 6);
      expect(policy.activePriceLevels, [1, 2, 3, 4, 5, 6]);
      expect(policy.priceLabelFor(5), 'Mayoreo');
      expect(policy.priceLabelFor(6), 'Precio 6');
    });
  });

  group('ProductSaleProfileInDb y TransferItem', () {
    test('perfil legacy sin salePrice5/6 usa cero', () {
      final profile = ProductSaleProfileInDb.fromJson({
        'branchId': 'b1',
        'productId': 'p1',
        'salePrice': 1000,
        'salePrice2': 0,
        'salePrice3': 0,
        'salePrice4': 0,
      });

      expect(profile.salePrice5, 0);
      expect(profile.salePrice6, 0);
    });

    test('UpdateProductSaleProfile omite nulls y envía 5/6', () {
      expect(
        UpdateProductSaleProfile(salePrice5: null).toJson().containsKey(
              'salePrice5',
            ),
        isFalse,
      );
      expect(
        UpdateProductSaleProfile(salePrice5: 5000).toJson()['salePrice5'],
        5000,
      );
    });

    test('TransferItem parsea y serializa 5/6', () {
      final item = TransferItem.fromJson({
        'id': 'p1',
        'name': 'Producto',
        'unitName': 'UND',
        'brandName': '',
        'quantity': 1,
        'cost': 1000,
        'salePrice': 1000,
        'salePrice2': 900,
        'salePrice3': 800,
        'salePrice4': 700,
        'salePrice5': 600,
        'salePrice6': 500,
      });

      expect(item.salePrice5, 600);
      expect(item.salePrice6, 500);
      expect(item.toJson()['salePrice5'], 600);
      expect(item.toJson()['salePrice6'], 500);
    });
  });

  group('policies con niveles 5/6', () {
    test('ClientPricePreferencePolicy acepta 5/6 con max 6 e ignora con max 4',
        () {
      const level5 = ClientPricePreferencePolicy(
        client: null,
        enabled: true,
        maxPriceLevel: 6,
      );
      expect(level5.maxPriceLevel, 6);

      final client5 = _buildClient(level: 5);
      expect(
        const ClientPricePreferencePolicy(
          client: null,
          enabled: true,
        ).maxPriceLevel,
        4,
      );
      expect(
        ClientPricePreferencePolicy(
          client: client5,
          enabled: true,
          maxPriceLevel: 6,
        ).preferredPriceLevel,
        5,
      );
      expect(
        ClientPricePreferencePolicy(
          client: client5,
          enabled: true,
        ).preferredPriceLevel,
        isNull,
      );

      expect(
        ClientPricePreferencePolicy.normalize(
          usePreferredPrice: true,
          defaultPriceLevel: 5,
        ),
        (usePreferredPrice: true, defaultPriceLevel: 5),
      );
      expect(
        ClientPricePreferencePolicy.normalize(
          usePreferredPrice: true,
          defaultPriceLevel: 5,
          maxPriceLevel: 4,
        ),
        (usePreferredPrice: false, defaultPriceLevel: 1),
      );
    });

    test('PriceConditionPolicy conserva 5/6 por defecto y filtra con max 4',
        () {
      const conditions = [
        PriceCondition(minQuantity: 10, priceLevel: 2),
        PriceCondition(minQuantity: 20, priceLevel: 5),
      ];

      expect(
        PriceConditionPolicy.normalize(conditions).map((c) => c.priceLevel),
        [2, 5],
      );
      expect(
        PriceConditionPolicy.normalize(
          conditions,
          maxPriceLevel: 4,
        ).map((c) => c.priceLevel),
        [2],
      );
    });

    test('priceForLevel soporta 5 y 6', () {
      final product = _buildProduct();

      expect(PriceConditionPolicy.priceForLevel(product.saleProfile, 5), 5000);
      expect(PriceConditionPolicy.priceForLevel(product.saleProfile, 6), 6000);
    });

    test('resolve aplica condiciones 5/6 solo con max 6', () {
      final product = _buildProduct(
        priceConditions: const [
          PriceCondition(minQuantity: 10, priceLevel: 5),
        ],
      );

      final enabled = const PriceConditionPolicy(
        enabled: true,
        maxPriceLevel: 6,
      ).resolve(product: product, baseQuantity: 10);
      final hidden = const PriceConditionPolicy(
        enabled: true,
        maxPriceLevel: 4,
      ).resolve(product: product, baseQuantity: 10);

      expect(enabled?.priceLevel, 5);
      expect(enabled?.priceInCents, 5000);
      expect(hidden, isNull);
    });

    test('SalePriceResolver respeta el máximo activo', () {
      final product = _buildProduct(
        priceConditions: const [
          PriceCondition(minQuantity: 10, priceLevel: 5),
        ],
      );

      final enabled = const SalePriceResolver(
        useClientPreferredPrices: true,
        usePriceConditions: true,
        maxPriceLevel: 6,
      ).resolve(product: product, baseQuantity: 10);
      final hidden = const SalePriceResolver(
        useClientPreferredPrices: true,
        usePriceConditions: true,
        maxPriceLevel: 4,
      ).resolve(product: product, baseQuantity: 10);

      expect(enabled.priceLevel, 5);
      expect(enabled.priceInCents, 5000);
      expect(hidden.priceLevel, 1);
      expect(hidden.priceInCents, 1000);
    });
  });
}
