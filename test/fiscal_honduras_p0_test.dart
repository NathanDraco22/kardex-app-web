import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/credit_notes/honduras_sar_credit_note_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/single_credit_note_template.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/credit_note_viewer.dart';
import 'package:kardex_business/kardex_business.dart';

CreditNoteInDb _sampleCreditNote({InvoiceFiscalData? fiscalData}) {
  return CreditNoteInDb(
    id: 'cn-1',
    docNumber: '00001',
    branchId: 'branch-1',
    clientId: 'client-1',
    clientInfo: ClientInfo(
      name: 'CONSUMIDOR FINAL',
      group: '',
      phone: '',
      address: '',
    ),
    type: CreditNoteType.amount,
    amount: 11500,
    description: 'Ajuste de precio',
    status: CreditNoteStatus.approved,
    createdBy: const UserInfo(id: 'u-1', name: 'Cajero'),
    createdAt: DateTime(2026, 12, 14),
    fiscalData: fiscalData,
  );
}

BranchInDb _sampleBranch() {
  return BranchInDb(
    id: 'branch-1',
    idCard: '08019000123456',
    name: 'Sucursal Central',
    address: 'Tegucigalpa',
    phone: '2222-0000',
    email: 'info@kardex.hn',
    isCommerce: true,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('FiscalPolicy & AppSettingsPolicy — H-14 y H-15', () {
    test('permite pagos mixtos y devoluciones cuando fiscal está desactivado', () {
      final settings = AppSettingModel.defaults.copyWith(
        useMixedPayments: true,
        fiscal: FiscalSettings.defaults,
      );
      final policy = AppSettingsPolicy(settings);

      expect(policy.fiscalPolicy.isFiscalEnabled, isFalse);
      expect(policy.fiscalPolicy.allowsMixedPayments, isTrue);
      expect(policy.fiscalPolicy.allowsDevolutions, isTrue);
      expect(policy.useMixedPayments, isTrue);
      expect(policy.allowsDevolutions, isTrue);
    });

    test('bloquea pagos mixtos y devoluciones cuando Honduras SAR está activo', () {
      final settings = AppSettingModel.defaults.copyWith(
        useMixedPayments: true,
        fiscal: const FiscalSettings(
          enabled: true,
          country: FiscalCountry.hn,
          regime: FiscalRegime.hondurasSar,
        ),
      );
      final policy = AppSettingsPolicy(settings);

      expect(policy.fiscalPolicy.isFiscalEnabled, isTrue);
      expect(policy.fiscalPolicy.allowsMixedPayments, isFalse);
      expect(policy.fiscalPolicy.allowsDevolutions, isFalse);
      expect(policy.useMixedPayments, isFalse);
      expect(policy.allowsDevolutions, isFalse);
    });
  });

  group('credit_note_viewer — H-04 Plantillas SAR', () {
    test('selecciona HondurasSarCreditNotePdfTemplate para NC Honduras SAR', () {
      final cn = _sampleCreditNote(
        fiscalData: const InvoiceFiscalData(
          country: 'HN',
          regime: 'hondurasSar',
          documentType: '06',
          fiscalNumber: '000-001-06-00000001',
          fiscalStatus: FiscalStatus.issued,
        ),
      );
      final template = buildCreditNotePdfTemplate(cn, _sampleBranch());

      expect(isHondurasSarCreditNote(cn), isTrue);
      expect(template, isA<HondurasSarCreditNotePdfTemplate>());
    });

    test('mantiene SingleCreditNoteTemplate para NC sin fiscalData', () {
      final cn = _sampleCreditNote();
      final template = buildCreditNotePdfTemplate(cn, _sampleBranch());

      expect(isHondurasSarCreditNote(cn), isFalse);
      expect(template, isA<SingleCreditNoteTemplate>());
    });
  });
}
