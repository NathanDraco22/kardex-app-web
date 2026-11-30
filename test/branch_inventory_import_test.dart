import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/imports/tools/import_templates.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  test('ImportTemplates.forType(branchInventory) genera plantilla de sucursal', () {
    final template = ImportTemplates.forType(ImportType.branchInventory);

    expect(template.fileName, 'plantilla_inventario_sucursal.csv');
    expect(template.columns, containsAll(['code', 'name', 'brandName', 'quantity', 'cost', 'price']));
    expect(template.columns, isNot(contains('unitName')));
    expect(template.content, startsWith('code,name,brandName,'));
  });
}
