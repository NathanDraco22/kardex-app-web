import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/finance/range_finance_report/widgets/bank_breakdown_sublist.dart';
import 'package:kardex_app_front/src/tools/bank_breakdown_helper.dart';
import 'package:kardex_app_front/widgets/bank_account_avatar.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('groupBankPayments', () {
    const bacPos = BankAccountSnapshot(
      id: 'ba_1',
      bankCode: 'HN_BAC',
      bankName: 'BAC Credomatic Honduras',
      accountName: 'BAC Ventas POS',
      holderName: 'Neptuno',
      accountNumber: '1234',
    );
    const sameNameAccount = BankAccountSnapshot(
      id: 'ba_2',
      bankCode: 'HN_FICOHSA',
      bankName: 'Banco Ficohsa',
      accountName: 'Ficohsa',
      holderName: '',
      accountNumber: '',
    );

    test('agrupa por bankAccountSnapshot cuando useBankAccounts=true y evita repetir nombre igual', () {
      final entries = groupBankPayments([
        (bankAccountSnapshot: bacPos, bankReference: 'REF-1', amount: 5000),
        (bankAccountSnapshot: bacPos, bankReference: 'REF-2', amount: 3000),
        (bankAccountSnapshot: sameNameAccount, bankReference: 'REF-3', amount: 4000),
      ], useBankAccounts: true);

      expect(entries, hasLength(2));
      expect(entries[0].bankAccountId, 'ba_1');
      expect(entries[0].bankCode, 'HN_BAC');
      expect(entries[0].bankName, 'BAC Credomatic — BAC Ventas POS');
      expect(entries[0].count, 2);
      expect(entries[0].totalCents, 8000);

      expect(entries[1].bankAccountId, 'ba_2');
      expect(entries[1].bankCode, 'HN_FICOHSA');
      expect(entries[1].bankName, 'Ficohsa');
      expect(entries[1].count, 1);
      expect(entries[1].totalCents, 4000);
    });

    test('mezcla documentos con snapshot y documentos históricos por bankReference', () {
      final entries = groupBankPayments([
        (bankAccountSnapshot: bacPos, bankReference: '111', amount: 5000),
        (bankAccountSnapshot: null, bankReference: 'LAFISE - 999', amount: 2500),
        (bankAccountSnapshot: null, bankReference: '123456', amount: 1000),
      ], useBankAccounts: true);

      expect(entries, hasLength(3));
      expect(entries[0].bankAccountId, 'ba_1');
      expect(entries[0].bankName, 'BAC Credomatic — BAC Ventas POS');
      expect(entries[1].bankAccountId, isNull);
      expect(entries[1].bankName, 'LAFISE');
      expect(entries[2].bankName, kUnspecifiedBankLabel);
    });

    test('hace fallback a bankReference cuando useBankAccounts=false', () {
      final entries = groupBankPayments([
        (bankAccountSnapshot: bacPos, bankReference: 'BAC - 111', amount: 5000),
        (bankAccountSnapshot: bacPos, bankReference: '12345', amount: 2000),
      ], useBankAccounts: false);

      expect(entries, hasLength(2));
      expect(entries[0].bankAccountId, isNull);
      expect(entries[0].bankCode, isNull);
      expect(entries[0].bankName, 'BAC');
      expect(entries[0].totalCents, 5000);
      expect(entries[1].bankName, kUnspecifiedBankLabel);
      expect(entries[1].totalCents, 2000);
    });
  });

  group('UserCashArqueoSummaryComposite & aggregate', () {
    test('parsea cardByBank y transferByBank con default vacío y los consolida', () {
      final u1 = UserCashArqueoSummaryComposite.fromJson({
        'userId': 'u1',
        'cardInvoicesTotal': 8000,
        'cardInvoicesCount': 2,
        'cardByBank': [
          {
            'bankAccountId': 'ba_1',
            'bankCode': 'HN_BAC',
            'label': 'BAC Credomatic — POS',
            'count': 2,
            'total': 8000,
          },
        ],
      }).toSummary();

      final u2 = UserCashArqueoSummaryComposite.fromJson({
        'userId': 'u2',
        'cardInvoicesTotal': 4000,
        'cardInvoicesCount': 1,
        'transferInvoicesTotal': 3000,
        'transferInvoicesCount': 1,
        'cardByBank': [
          {
            'bankAccountId': 'ba_1',
            'bankCode': 'HN_BAC',
            'label': 'BAC Credomatic — POS',
            'count': 1,
            'total': 4000,
          },
        ],
        'transferByBank': [
          {
            'label': 'LAFISE',
            'count': 1,
            'total': 3000,
          },
        ],
      }).toSummary();

      final u3 = UserCashArqueoSummaryComposite.fromJson({
        'userId': 'u3',
      }).toSummary();
      expect(u3.cardByBank, isEmpty);
      expect(u3.transferByBank, isEmpty);

      final consolidated = UserCashArqueoPolicy.aggregate([u1, u2, u3]);
      expect(consolidated.cardByBank, hasLength(1));
      expect(consolidated.cardByBank.first.bankAccountId, 'ba_1');
      expect(consolidated.cardByBank.first.bankCode, 'HN_BAC');
      expect(consolidated.cardByBank.first.count, 3);
      expect(consolidated.cardByBank.first.total, 12000);

      expect(consolidated.transferByBank, hasLength(1));
      expect(consolidated.transferByBank.first.label, 'LAFISE');
      expect(consolidated.transferByBank.first.total, 3000);
    });
  });

  group('BankBreakdownSublist widget', () {
    testWidgets('muestra BankAccountAvatar cuando entry.bankCode no es null', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BankBreakdownSublist(
              entries: [
                BankBreakdownEntry(
                  bankName: 'BAC Credomatic — POS',
                  count: 2,
                  totalCents: 5000,
                  bankAccountId: 'ba_1',
                  bankCode: 'HN_BAC',
                ),
                BankBreakdownEntry(
                  bankName: kUnspecifiedBankLabel,
                  count: 1,
                  totalCents: 1000,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(BankAccountAvatar), findsOneWidget);
      expect(find.text('BAC Credomatic — POS (2)'), findsOneWidget);
      expect(find.text('$kUnspecifiedBankLabel (1)'), findsOneWidget);
    });
  });
}
