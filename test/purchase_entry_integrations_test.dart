import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/extensiones.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('EntryHistoryInDb.source', () {
    Map<String, dynamic> baseJson() {
      return {
        'supplierId': 's1',
        'supplier': {'name': 'Proveedor Uno'},
        'docNumber': 'F-001',
        'docDate': 1700000000000,
        'branchId': 'b1',
        'description': 'Compra',
        'items': <Map<String, dynamic>>[],
        'id': 'pe1',
        'createdAt': 1700000000000,
        'createdBy': {'id': 'u1', 'name': 'Usuario'},
      };
    }

    test('documentos viejos sin source se interpretan como entry', () {
      final history = EntryHistoryInDb.fromJson(baseJson());
      expect(history.source, 'entry');
      expect(history.toJson()['source'], 'entry');
    });

    test('source purchase se conserva al serializar', () {
      final json = baseJson()..['source'] = 'purchase';
      final history = EntryHistoryInDb.fromJson(json);
      expect(history.source, 'purchase');
      expect(history.toJson()['source'], 'purchase');
    });
  });

  group('TransactionSubType.purchase', () {
    test('fromJson reconoce el subtipo purchase', () {
      final transaction = BaseProductTransaction.fromJson({
        'documentId': 'pe1',
        'docNumber': 'C-0001',
        'type': 'entry',
        'subtype': 'purchase',
        'productId': 'p1',
        'branchId': 'b1',
        'quantity': 360,
        'averageCost': 6413,
        'resultStock': 360,
      });

      expect(transaction.subtype, TransactionSubType.purchase);
      expect(transaction.toJson()['subtype'], 'purchase');
    });

    test('la etiqueta visible es Compra', () {
      expect(TransactionSubType.purchase.value, 'Compra');
    });
  });
}
