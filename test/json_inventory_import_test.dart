import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/imports/cubit/imports_cubit.dart';
import 'package:kardex_app_front/src/modules/imports/cubit/imports_state.dart';
import 'package:kardex_app_front/src/modules/imports/dialogs/json_inventory_guide_dialog.dart';
import 'package:kardex_app_front/src/modules/imports/tools/import_templates.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeImportsRepository implements ImportsRepository {
  ImportType? lastPreviewType;
  ImportType? lastImportType;
  String? lastBranchId;
  String? lastExportBranchId;

  ImportPreviewResult previewResponse = const ImportPreviewResult(
    status: 'success',
    isValid: true,
    importType: 'jsonInventory',
    totalRows: 3,
    totalQuantity: 50,
    totalCost: 92500,
    totalPrice: 150000,
  );

  ImportResult importResponse = const ImportResult(
    status: 'success',
    message: 'Inventario JSON importado correctamente',
    importedCount: 3,
  );

  Uint8List exportBytes = Uint8List.fromList(
    utf8.encode('{"schemaVersion":1,"branchId":"branch-1","products":[]}'),
  );

  Object? errorToThrow;

  @override
  ImportsDataSource get importsDataSource => ImportsDataSource.instance;

  @override
  Future<ImportPreviewResult> previewImport({
    required ImportType type,
    required Uint8List bytes,
    required String fileName,
    String? branchId,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastPreviewType = type;
    lastBranchId = branchId;
    return previewResponse;
  }

  @override
  Future<ImportResult> importCsv({
    required ImportType type,
    required Uint8List bytes,
    required String fileName,
    required String branchId,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastImportType = type;
    lastBranchId = branchId;
    return importResponse;
  }

  @override
  Future<Uint8List> exportInventoryJson(String branchId) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastExportBranchId = branchId;
    return exportBytes;
  }
}

class _FakeClientsRepository extends Fake implements ClientsRepository {}

class _FakeSuppliersRepository extends Fake implements SuppliersRepository {}

void main() {
  group('ImportTemplates JSON', () {
    test('jsonInventoryTemplate genera JSON válido con schemaVersion 1 y producto con variantes', () {
      final raw = ImportTemplates.jsonInventoryTemplate();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      expect(decoded['schemaVersion'], 1);
      expect(decoded['exportedAt'], isA<int>());
      final products = decoded['products'] as List<dynamic>;
      expect(products.length, greaterThanOrEqualTo(2));

      final simpleProduct = products.first as Map<String, dynamic>;
      expect(simpleProduct['isVariantParent'], isFalse);
      expect(simpleProduct['cost'], isA<int>());
      final simplePrices = simpleProduct['prices'] as Map<String, dynamic>;
      expect(simplePrices['salePrice'], isA<int>());

      final variantProduct = products.cast<Map<String, dynamic>>().firstWhere(
            (p) => p['isVariantParent'] == true,
          );
      final axes = variantProduct['variantAxes'] as List<dynamic>;
      final variants = variantProduct['variants'] as List<dynamic>;
      expect(axes, ['Talla', 'Color']);
      expect(variants, isNotEmpty);
      final firstVariant = variants.first as Map<String, dynamic>;
      expect(firstVariant['variantAttributes'], {'Talla': 'S', 'Color': 'Negro'});
      expect((firstVariant['prices'] as Map<String, dynamic>)['salePrice'], 3500);

      final template = ImportTemplates.forType(ImportType.jsonInventory);
      expect(template.fileName, 'plantilla_inventario_completo.json');
      expect(template.content, raw);
    });
  });

  group('ImportsCubit JSON Inventory', () {
    late _FakeImportsRepository importsRepository;
    late ImportsCubit cubit;

    setUp(() {
      importsRepository = _FakeImportsRepository();
      cubit = ImportsCubit(
        importsRepository: importsRepository,
        clientsRepository: _FakeClientsRepository(),
        suppliersRepository: _FakeSuppliersRepository(),
      );
    });

    tearDown(() async {
      await cubit.close();
    });

    test('previewFile y importFile funcionan con ImportType.jsonInventory', () async {
      final bytes = Uint8List.fromList(utf8.encode(ImportTemplates.jsonInventoryTemplate()));

      final preview = await cubit.previewFile(
        type: ImportType.jsonInventory,
        bytes: bytes,
        fileName: 'inventario.json',
        branchId: 'branch-1',
      );

      expect(preview, isNotNull);
      expect(preview!.isValid, isTrue);
      expect(preview.importType, 'jsonInventory');
      expect(importsRepository.lastPreviewType, ImportType.jsonInventory);
      expect(importsRepository.lastBranchId, 'branch-1');

      final result = await cubit.importFile(
        type: ImportType.jsonInventory,
        bytes: bytes,
        fileName: 'inventario.json',
        branchId: 'branch-1',
      );

      expect(result, isNotNull);
      expect(result!.importedCount, 3);
      expect(importsRepository.lastImportType, ImportType.jsonInventory);
      expect(cubit.state, isA<ImportsSuccess>());
      final successState = cubit.state as ImportsSuccess;
      expect(successState.type, ImportType.jsonInventory);
    });

    test('exportInventoryJson emite ImportsExportSuccess y retorna bytes', () async {
      final bytes = await cubit.exportInventoryJson('branch-99');

      expect(bytes, isNotNull);
      expect(importsRepository.lastExportBranchId, 'branch-99');
      expect(cubit.state, isA<ImportsExportSuccess>());
      final successState = cubit.state as ImportsExportSuccess;
      expect(successState.fileName, 'inventory_branch-99.json');
      expect(successState.bytes, importsRepository.exportBytes);
    });

    test('exportInventoryJson emite ImportsExportError cuando falla', () async {
      importsRepository.errorToThrow = Exception('Error de red');

      final bytes = await cubit.exportInventoryJson('branch-99');

      expect(bytes, isNull);
      expect(cubit.state, isA<ImportsExportError>());
      final errorState = cubit.state as ImportsExportError;
      expect(errorState.message, contains('Error de red'));
    });
  });

  group('JsonInventoryGuideDialog', () {
    testWidgets('muestra reglas, JSON de muestra y botones de copiar y descargar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showJsonInventoryGuideDialog(context),
                child: const Text('Abrir guía'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir guía'));
      await tester.pumpAndSettle();

      expect(
        find.text('Guía y JSON de muestra — Inventario Completo'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('json_guide_copy_btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('json_guide_download_btn')),
        findsOneWidget,
      );
      expect(find.textContaining('"schemaVersion": 1'), findsOneWidget);
    });
  });
}
