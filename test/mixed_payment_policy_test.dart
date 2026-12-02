import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('MixedPaymentPolicy', () {
    test('permite pago combinado exacto entre efectivo, tarjeta y transferencia', () {
      final decision = MixedPaymentPolicy.evaluate(
        total: 10000,
        parts: const [
          MixedPaymentPart(method: PaymentType.cash, amount: 3000),
          MixedPaymentPart(
            method: PaymentType.card,
            amount: 4000,
            bankReference: 'BAC-100',
          ),
          MixedPaymentPart(
            method: PaymentType.transfer,
            amount: 3000,
            bankReference: 'LAFISE-200',
          ),
        ],
      );

      expect(decision.allowed, isTrue);
      expect(decision.resolvedMethod, PaymentType.mixed);
      expect(decision.totalAssigned, 10000);
      expect(decision.remainingAmount, 0);
      expect(decision.changeAmount, 0);
    });

    test('calcula cambio cuando el excedente proviene de efectivo', () {
      final decision = MixedPaymentPolicy.evaluate(
        total: 10000,
        parts: const [
          MixedPaymentPart(method: PaymentType.cash, amount: 5000),
          MixedPaymentPart(method: PaymentType.card, amount: 6000),
        ],
      );

      expect(decision.allowed, isTrue);
      expect(decision.resolvedMethod, PaymentType.mixed);
      expect(decision.changeAmount, 1000);
    });

    test('rechaza excedente si no hay efectivo', () {
      final decision = MixedPaymentPolicy.evaluate(
        total: 10000,
        parts: const [
          MixedPaymentPart(method: PaymentType.card, amount: 6000),
          MixedPaymentPart(method: PaymentType.transfer, amount: 5000),
        ],
      );

      expect(decision.allowed, isFalse);
    });

    test('rechaza crédito dentro de pago combinado', () {
      final decision = MixedPaymentPolicy.evaluate(
        total: 10000,
        parts: const [
          MixedPaymentPart(method: PaymentType.cash, amount: 5000),
          MixedPaymentPart(method: PaymentType.credit, amount: 5000),
        ],
      );

      expect(decision.allowed, isFalse);
    });

    test('normaliza a método simple cuando solo un método tiene monto > 0', () {
      final decision = MixedPaymentPolicy.evaluate(
        total: 10000,
        parts: const [
          MixedPaymentPart(method: PaymentType.card, amount: 10000),
        ],
      );

      expect(decision.allowed, isTrue);
      expect(decision.resolvedMethod, PaymentType.card);
    });

    test('serializa mixedPayments y isMixedPayment en modelos', () {
      const part = MixedPaymentPart(
        method: PaymentType.card,
        amount: 4500,
        bankReference: 'BAC-99',
      );
      final parsedPart = MixedPaymentPart.fromJson(part.toJson());
      expect(parsedPart.method, PaymentType.card);
      expect(parsedPart.amount, 4500);
      expect(parsedPart.bankReference, 'BAC-99');

      final receipt = CreateReceipt(
        branchId: 'b-1',
        clientId: 'c-1',
        clientInfo: ClientInfo(name: 'Demo', group: 'General'),
        appliedInvoices: [
          AppliedInvoice(invoiceId: 'i-1', docNumber: 'FAC-1', amountApplied: 4500),
        ],
        appliedDevolutions: const [],
        paymentMethod: PaymentMethod.card,
        total: 4500,
        createdBy: const UserInfo(id: 'u-1', name: 'Cajero'),
        isMixedPayment: true,
      );
      expect(receipt.toJson()['isMixedPayment'], isTrue);
    });

    test('PaymentType.tryFromApi tolera valores desconocidos o nulos', () {
      expect(PaymentType.tryFromApi('mixed'), PaymentType.mixed);
      expect(PaymentType.tryFromApi('MIXED'), PaymentType.mixed);
      expect(PaymentType.tryFromApi('future_method'), PaymentType.other);
      expect(PaymentType.tryFromApi(null), PaymentType.other);
    });

    test('ReceiptTotal separa abonos regulares de mixtos', () {
      final total = ReceiptTotal.fromJson({
        'paymentMethod': 'card',
        'total': 1000,
        'count': 3,
        'mixedTotal': 600,
        'mixedCount': 2,
      });
      expect(total.regularTotal, 400);
      expect(total.regularCount, 1);
    });

    test('UserCashArqueoPolicy.summarize incluye tarjeta y transferencia mixta', () {
      final summary = UserCashArqueoPolicy.summarize(
        TotalsResult(
          branchId: 'b-1',
          invoices: const [],
          detailInvoices: const [],
          detailReceipts: const [],
          receipts: [
            ReceiptTotal(
              paymentMethod: PaymentMethod.cash,
              total: 400,
              count: 1,
              mixedTotal: 400,
              mixedCount: 1,
            ),
            ReceiptTotal(
              paymentMethod: PaymentMethod.card,
              total: 600,
              count: 1,
              mixedTotal: 600,
              mixedCount: 1,
            ),
            ReceiptTotal(
              paymentMethod: PaymentMethod.transfer,
              total: 500,
              count: 2,
              mixedTotal: 200,
              mixedCount: 1,
            ),
          ],
        ),
      );
      expect(summary.cashReceiptsTotal, 400);
      expect(summary.cardInvoicesTotal, 600);
      expect(summary.cardInvoicesCount, 1);
      expect(summary.transferInvoicesTotal, 200);
      expect(summary.transferInvoicesCount, 1);
      expect(summary.totalGeneral, 1200);
    });

    test('useMixedPayments en AppSettingModel y AppSettingsPolicy inicia en false', () {
      expect(AppSettingModel.defaults.useMixedPayments, isFalse);
      expect(const AppSettingsPolicy().useMixedPayments, isFalse);
      final enabled = AppSettingModel.fromJson({'useMixedPayments': true});
      expect(AppSettingsPolicy(enabled).useMixedPayments, isTrue);
    });
  });
}
