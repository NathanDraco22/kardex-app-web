import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/show_doc_viewer.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Map<String, dynamic> buildTxJson({
    String documentId = 'doc-1',
    String docNumber = '0001',
    bool? hasDocument,
  }) {
    return {
      'id': 'tx-1',
      'createdAt': 1700000000000,
      'documentId': documentId,
      'docNumber': docNumber,
      'hasDocument': ?hasDocument,
      'type': 'entry',
      'subtype': 'adjustment',
      'productId': 'prod-1',
      'branchId': 'branch-1',
      'quantity': 10,
      'averageCost': 500,
      'resultStock': 10,
    };
  }

  group('ProductTransactionInDb.hasDocument / canOpenDocument', () {
    test('defaults hasDocument to true when omitted in JSON', () {
      final tx = ProductTransactionInDb.fromJson(buildTxJson());
      expect(tx.hasDocument, isTrue);
      expect(tx.canOpenDocument, isTrue);
      expect(tx.toJson()['hasDocument'], isTrue);
    });

    test('parses hasDocument=false and disables canOpenDocument', () {
      final tx = ProductTransactionInDb.fromJson(
        buildTxJson(
          documentId: 'JI-12345678',
          docNumber: 'JI-12345678',
          hasDocument: false,
        ),
      );
      expect(tx.hasDocument, isFalse);
      expect(tx.canOpenDocument, isFalse);
      expect(tx.toJson()['hasDocument'], isFalse);
    });

    test('treats legacy documentId "0000" as non-openable even if hasDocument is omitted', () {
      final legacyTx = ProductTransactionInDb.fromJson(
        buildTxJson(documentId: '0000', docNumber: '0000'),
      );
      expect(legacyTx.hasDocument, isTrue);
      expect(legacyTx.canOpenDocument, isFalse);
    });

    test('keeps init import documentId "0000-branch" openable', () {
      final initImportTx = ProductTransactionInDb.fromJson(
        buildTxJson(documentId: '0000-b1', docNumber: '0000'),
      );
      expect(initImportTx.hasDocument, isTrue);
      expect(initImportTx.canOpenDocument, isTrue);
    });
  });

  group('ProductTransactionDocLabel & showDocumentViewer', () {
    testWidgets('renders "Sin documento" and showDocumentViewer returns early when !canOpenDocument', (
      tester,
    ) async {
      final tx = ProductTransactionInDb.fromJson(
        buildTxJson(
          documentId: '0000',
          docNumber: '0000',
          hasDocument: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => InkWell(
                onTap: () => showDocumentViewer(context, tx),
                child: ProductTransactionDocLabel(transaction: tx),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Sin documento'), findsOneWidget);
      expect(find.text('#0000'), findsNothing);

      await tester.tap(find.text('Sin documento'));
      await tester.pumpAndSettle();
      expect(find.text('Sin documento'), findsOneWidget);
    });
  });
}
