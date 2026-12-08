import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/cubits/bank_account_cubit/read_bank_account_cubit.dart';
import 'package:kardex_app_front/widgets/dropdown/bank_account_selector_dropdown.dart';
import 'package:kardex_business/kardex_business.dart';

class _FakeBankAccountsRepository extends BankAccountsRepository {
  _FakeBankAccountsRepository(this.accounts)
      : super(BankAccountsDataSource());

  final List<BankAccountModel> accounts;

  @override
  Future<List<BankAccountModel>> getAllBankAccounts({
    bool onlyActive = false,
  }) async {
    if (!onlyActive) return accounts;
    return accounts.where((a) => a.isActive && !a.isDeleted).toList();
  }
}

void main() {
  group('Payment models with bankAccountId & bankAccountSnapshot', () {
    const snapshot = BankAccountSnapshot(
      id: 'ba_1',
      bankCode: 'HN_BAC',
      bankName: 'BAC Credomatic Honduras',
      accountName: 'BAC Ventas POS',
      holderName: 'Inversiones Neptuno S.A.',
      accountNumber: '901234567',
    );

    test('MixedPaymentPart serializa bankAccountId y parsea bankAccountSnapshot', () {
      const part = MixedPaymentPart(
        method: PaymentType.transfer,
        amount: 5000,
        bankReference: 'REF-123',
        bankAccountId: 'ba_1',
      );
      final json = part.toJson();
      expect(json['bankAccountId'], 'ba_1');

      final parsed = MixedPaymentPart.fromJson({
        ...json,
        'bankAccountSnapshot': snapshot.toJson(),
      });
      expect(parsed.bankAccountId, 'ba_1');
      expect(parsed.bankAccountSnapshot, isNotNull);
      expect(parsed.bankAccountSnapshot!.accountName, 'BAC Ventas POS');
    });

    test('CreateInvoice y InvoiceInDb soportan bankAccountId y bankAccountSnapshot', () {
      final clientInfo = ClientInfo(name: 'Cliente Demo', group: 'General');
      const userInfo = UserInfo(id: 'u1', name: 'Cajero');
      final invoice = CreateInvoice(
        branchId: 'b1',
        clientId: 'c1',
        clientInfo: clientInfo,
        docNumber: 'INV-1',
        saleItems: const [],
        status: InvoiceStatus.paid,
        paymentType: PaymentType.transfer,
        bankReference: '9988',
        bankAccountId: 'ba_1',
        totalCost: 1000,
        total: 1500,
        createdBy: userInfo,
      );

      expect(invoice.toJson()['bankAccountId'], 'ba_1');

      final cashCopy = invoice.copyWithPaymentMethod(
        PaymentType.cash,
        null,
        bankAccountId: null,
      );
      expect(cashCopy.bankAccountId, isNull);
      expect(cashCopy.toJson().containsKey('bankAccountId'), isFalse);

      final fromDb = InvoiceInDb.fromJson({
        ...invoice.toJson(),
        'id': 'inv_1',
        'createdAt': 1733660000,
        'bankAccountSnapshot': snapshot.toJson(),
      });
      expect(fromDb.bankAccountId, 'ba_1');
      expect(fromDb.bankAccountSnapshot?.bankCode, 'HN_BAC');
    });

    test('CreateReceipt y ReceiptInDb soportan bankAccountId y bankAccountSnapshot', () {
      final clientInfo = ClientInfo(name: 'Cliente Demo', group: 'General');
      const userInfo = UserInfo(id: 'u1', name: 'Cajero');
      final receipt = CreateReceipt(
        branchId: 'b1',
        clientId: 'c1',
        clientInfo: clientInfo,
        appliedInvoices: const [],
        appliedDevolutions: const [],
        paymentMethod: PaymentMethod.card,
        bankReference: '1234',
        bankAccountId: 'ba_1',
        total: 1000,
        createdBy: userInfo,
      );

      expect(receipt.toJson()['bankAccountId'], 'ba_1');

      final fromDb = ReceiptInDb.fromJson({
        ...receipt.toJson(),
        'id': 'rec_1',
        'createdAt': 1733660000,
        'bankAccountSnapshot': snapshot.toJson(),
      });
      expect(fromDb.bankAccountId, 'ba_1');
      expect(fromDb.bankAccountSnapshot?.accountName, 'BAC Ventas POS');
    });
  });

  group('BankAccountSelectorDropdown', () {
    const active1 = BankAccountModel(
      id: 'ba_1',
      bankCode: 'HN_BAC',
      bankName: 'BAC Credomatic Honduras',
      countryCode: 'HN',
      accountName: 'BAC Ventas POS',
      holderName: 'Inversiones Neptuno',
      accountNumber: '901234567',
      isActive: true,
      createdAt: 1,
    );
    const active2 = BankAccountModel(
      id: 'ba_2',
      bankCode: 'HN_FICOHSA',
      bankName: 'Banco Ficohsa',
      countryCode: 'HN',
      accountName: 'Ficohsa Transferencias',
      holderName: '',
      accountNumber: '',
      isActive: true,
      createdAt: 2,
    );
    const inactive = BankAccountModel(
      id: 'ba_3',
      bankCode: 'OTHER',
      bankName: 'Cooperativa Inactiva',
      accountName: 'Cuenta Inactiva',
      isActive: false,
      createdAt: 3,
    );

    Widget buildHost({
      required ReadBankAccountCubit cubit,
      required String? selectedId,
      required ValueChanged<BankAccountModel?> onChanged,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Material(
            child: BlocProvider.value(
              value: cubit,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: BankAccountSelectorDropdown(
                  selectedBankAccountId: selectedId,
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('muestra aviso claro cuando hay 0 cuentas activas', (tester) async {
      final repo = _FakeBankAccountsRepository([inactive]);
      final cubit = ReadBankAccountCubit(repo);
      addTearDown(() {
        cubit.close();
        repo.disposeReactiveRepo();
      });
      await cubit.loadAll();

      await tester.pumpWidget(
        buildHost(
          cubit: cubit,
          selectedId: null,
          onChanged: (_) {},
        ),
      );
      await tester.pump();

      expect(
        find.textContaining('No hay cuentas bancarias activas configuradas'),
        findsOneWidget,
      );
    });

    testWidgets('auto-selecciona cuando hay exactamente 1 cuenta activa', (tester) async {
      final repo = _FakeBankAccountsRepository([active1, inactive]);
      final cubit = ReadBankAccountCubit(repo);
      addTearDown(() {
        cubit.close();
        repo.disposeReactiveRepo();
      });
      await cubit.loadAll();

      BankAccountModel? selected;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return buildHost(
              cubit: cubit,
              selectedId: selected?.id,
              onChanged: (acc) => setState(() => selected = acc),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(selected, isNotNull);
      expect(selected!.id, 'ba_1');
      expect(find.text('BAC Credomatic — BAC Ventas POS'), findsOneWidget);
    });

    testWidgets('filtra solo cuentas activas cuando hay múltiples', (tester) async {
      final repo = _FakeBankAccountsRepository([active1, active2, inactive]);
      final cubit = ReadBankAccountCubit(repo);
      addTearDown(() {
        cubit.close();
        repo.disposeReactiveRepo();
      });
      await cubit.loadAll();

      BankAccountModel? selected;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return buildHost(
              cubit: cubit,
              selectedId: selected?.id,
              onChanged: (acc) => setState(() => selected = acc),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(selected, isNull);

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();

      expect(find.text('BAC Credomatic — BAC Ventas POS'), findsWidgets);
      expect(find.text('Ficohsa — Ficohsa Transferencias'), findsWidgets);
      expect(find.textContaining('Cuenta Inactiva'), findsNothing);

      await tester.tap(find.text('Ficohsa — Ficohsa Transferencias').last);
      await tester.pumpAndSettle();

      expect(selected?.id, 'ba_2');
    });
  });
}
