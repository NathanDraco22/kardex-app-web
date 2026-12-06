import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('Producto name2', () {
    test('ProductInDb.fromJson usa name2 vacío si no viene', () {
      final product = ProductInDb.fromJson({
        'id': 'p1',
        'name': 'Acetaminofén',
        'unitName': 'Tableta',
        'createdAt': 1700000000000,
      });

      expect(product.name2, isEmpty);
      expect(product.toJson()['name2'], '');
    });

    test('ProductInDb.fromJson lee name2', () {
      final product = ProductInDb.fromJson({
        'id': 'p1',
        'name': 'Acetaminofén',
        'name2': 'Paracetamol',
        'unitName': 'Tableta',
        'createdAt': 1700000000000,
      });

      expect(product.name2, 'Paracetamol');
    });

    test('CreateProduct conserva name2 al serializar', () {
      final product = CreateProduct(
        name: 'Acetaminofén',
        name2: 'Paracetamol',
        unitName: 'Tableta',
        categoryName: null,
        tags: const [],
        hasIva: false,
      );

      expect(product.toJson()['name2'], 'Paracetamol');
    });

    test('UpdateProduct omite name2 nulo y lo envía si existe', () {
      expect(UpdateProduct().toJson().containsKey('name2'), isFalse);
      expect(
        UpdateProduct(name2: 'Paracetamol').toJson()['name2'],
        'Paracetamol',
      );
    });
  });

  group('Ajuste global de segundo nombre', () {
    test('defaults: campo oculto y etiqueta "Nombre 2"', () {
      const settings = AppSettingModel(id: 'Default', createdAt: 0);

      expect(settings.useProductName2, isFalse);
      expect(settings.productName2Label, 'Nombre 2');
    });

    test('fromJson normaliza etiqueta vacía y recorta a 16', () {
      final legacy = AppSettingModel.fromJson({'id': 'Default', 'createdAt': 0});
      expect(legacy.productName2Label, 'Nombre 2');

      final long = AppSettingModel.fromJson({
        'id': 'Default',
        'createdAt': 0,
        'productName2Label': '12345678901234567',
      });
      expect(long.productName2Label, '1234567890123456');
    });

    test('normalizeProductName2Label recorta y aplica fallback', () {
      expect(AppSettingModel.normalizeProductName2Label('   '), 'Nombre 2');
      expect(
        AppSettingModel.normalizeProductName2Label('  Nombre Químico  '),
        'Nombre Químico',
      );
      expect(
        AppSettingModel.normalizeProductName2Label('12345678901234567'),
        '1234567890123456',
      );
    });

    test('UpdateAppSetting envía solo lo modificado y normaliza el label', () {
      expect(const UpdateAppSetting().toJson(), isEmpty);
      expect(
        const UpdateAppSetting(useProductName2: true).toJson(),
        {'useProductName2': true},
      );
      expect(
        const UpdateAppSetting(productName2Label: '  Nombre Genérico  ').toJson(),
        {'productName2Label': 'Nombre Genérico'},
      );
    });

    test('policy expone visibilidad y etiqueta normalizada', () {
      const settings = AppSettingModel(
        id: 'Default',
        createdAt: 0,
        useProductName2: true,
        productName2Label: 'Nombre Químico',
      );
      const policy = AppSettingsPolicy(settings);

      expect(policy.showProductName2Field, isTrue);
      expect(policy.productName2Label, 'Nombre Químico');
    });
  });
}
