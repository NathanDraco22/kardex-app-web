import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/credit_notes/honduras_sar_credit_note_pdf_template.dart';
import 'package:kardex_app_front/src/tools/printers/credit_note_templates/honduras_sar_credit_note_ticket_template.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_business/kardex_business.dart';

SaleItem _buildReturnedItem({
  required String id,
  required String name,
  required int price,
  int quantity = 1,
  TaxCategory taxCategory = TaxCategory.taxed,
  double taxRate = 15.0,
}) {
  final subTotal = price * quantity;
  return SaleItem(
    product: ProductItem(
      id: id,
      name: name,
      unitName: 'Unidad',
    ),
    selectedPrice: 1,
    quantity: quantity,
    cost: price ~/ 2,
    price: price,
    subTotal: subTotal,
    totalDiscount: 0,
    total: subTotal,
    taxCategory: taxCategory,
    taxRate: taxRate,
  );
}

CreditNoteInDb _buildSarCreditNote({
  CreditNoteStatus status = CreditNoteStatus.approved,
  CreditNoteType type = CreditNoteType.devolution,
  bool includeFiscalData = true,
}) {
  final items = type == CreditNoteType.devolution
      ? [
          _buildReturnedItem(
            id: 'prod-1',
            name: 'Producto Devuelto 15%',
            price: 10000,
            quantity: 1,
            taxCategory: TaxCategory.taxed,
            taxRate: 15.0,
          ),
        ]
      : const <SaleItem>[];

  final sarProps = HondurasSarProps(
    cai: '987654-123456-7890AB-CDEF01-234567-89',
    authorizedRangeStart: '000-001-06-00000001',
    authorizedRangeEnd: '000-001-06-00000500',
    emissionDeadline: '2026-12-31',
    buyerType: HondurasBuyerType.taxpayer,
    buyerIdType: HondurasBuyerIdType.rtn,
    buyerIdNumber: '08011999123456',
    sourceInvoiceFiscalNumber: '000-001-01-00000042',
    sourceInvoiceCai: '254F8A-123456-7890AB-CDEF01-234567-89',
    sourceInvoiceDate: DateTime(2026, 6, 1, 10, 30).millisecondsSinceEpoch,
    creditNoteReason: 'Devolución por mercadería dañada',
  );

  return CreditNoteInDb(
    id: 'cn-hn-1',
    branchId: 'branch-1',
    clientId: 'client-1',
    clientInfo: ClientInfo(
      name: 'Comercial Cliente S.A.',
      group: 'General',
      cardId: '08011999123456',
    ),
    type: type,
    docNumber: '000-001-06-00000005',
    originalInvoiceId: 'inv-hn-1',
    originalInvoiceDocNumber: '000-001-01-00000042',
    returnedItems: items,
    amount: 11500,
    description: 'Devolución por mercadería dañada',
    status: status,
    createdBy: const UserInfo(id: 'user-1', name: 'Cajero SAR'),
    createdAt: DateTime(2026, 6, 2, 14, 15),
    fiscalData: includeFiscalData
        ? InvoiceFiscalData(
            country: 'HN',
            regime: 'hondurasSar',
            documentType: '06',
            fiscalStatus: status == CreditNoteStatus.cancelled
                ? FiscalStatus.invalidated
                : FiscalStatus.issued,
            fiscalNumber: '000-001-06-00000005',
            currencyCode: 'HNL',
            taxBreakdown: const FiscalTaxBreakdown(
              taxLines: [
                FiscalTaxLine(rate: 15.0, baseAmount: 10000, taxAmount: 1500),
              ],
              totalTax: 1500,
            ),
            props: sarProps.toMap(),
          )
        : null,
  );
}

BranchInDb _buildSarBranch() {
  return BranchInDb(
    id: 'branch-1',
    name: 'Sucursal Tegucigalpa',
    idCard: '08011999123456',
    address: 'Blvd. Morazán, Tegucigalpa',
    email: 'facturacion@empresa.hn',
    phone: '2222-0000',
    createdAt: DateTime(2026, 1, 1),
  );
}

FiscalPolicy _buildHondurasFiscalPolicy() {
  return FiscalPolicy(
    FiscalSettings(
      enabled: true,
      country: FiscalCountry.hn,
      regime: FiscalRegime.hondurasSar,
      pricesIncludeTax: false,
      props: const HondurasEmisorProps(
        legalName: 'Comercial Ejemplo S. de R.L.',
        commercialName: 'Tienda Ejemplo',
        rtn: '08011999123456',
        headquartersAddress: 'Col. Palmira, Tegucigalpa',
        email: 'info@empresa.hn',
        phone: '2233-4455',
      ).toMap(),
    ),
  );
}

void main() {
  group('Honduras SAR Fase 1B - Modelo CreditNote', () {
    test('retrocompatibilidad CreditNoteInDb.fromJson sin fiscalData', () {
      final legacyJson = <String, dynamic>{
        'id': 'cn-legacy-1',
        'branchId': 'branch-1',
        'clientId': 'client-1',
        'clientInfo': ClientInfo(name: 'Cliente Legacy', group: 'General').toJson(),
        'type': 'amount',
        'docNumber': 'NC-0001',
        'originalInvoiceId': '',
        'originalInvoiceDocNumber': '',
        'returnedItems': const [],
        'amount': 5000,
        'description': 'Ajuste comercial',
        'status': 'approved',
        'createdBy': const UserInfo(id: 'u1', name: 'Admin').toJson(),
        'createdAt': DateTime(2026, 5, 1).millisecondsSinceEpoch,
      };

      final parsed = CreditNoteInDb.fromJson(legacyJson);
      expect(parsed.fiscalData, isNull);
      expect(parsed.toJson().containsKey('fiscalData'), isFalse);
    });

    test('round-trip CreditNoteInDb.fromJson / toJson con fiscalData SAR 06', () {
      final note = _buildSarCreditNote();
      final json = note.toJson();

      expect(json.containsKey('fiscalData'), isTrue);

      final roundTrip = CreditNoteInDb.fromJson(json);
      expect(roundTrip.fiscalData, isNotNull);
      expect(roundTrip.fiscalData!.country, 'HN');
      expect(roundTrip.fiscalData!.regime, 'hondurasSar');
      expect(roundTrip.fiscalData!.documentType, '06');
      expect(roundTrip.fiscalData!.fiscalNumber, '000-001-06-00000005');

      final props = HondurasSarProps.fromMap(roundTrip.fiscalData!.props);
      expect(props.sourceInvoiceFiscalNumber, '000-001-01-00000042');
      expect(props.sourceInvoiceCai, '254F8A-123456-7890AB-CDEF01-234567-89');
      expect(props.creditNoteReason, 'Devolución por mercadería dañada');
      expect(props.buyerIdNumber, '08011999123456');
    });
  });

  group('Honduras SAR Fase 1B - Templates PDF A4 y Ticket 58mm / 80mm', () {
    test('HondurasSarCreditNotePdfTemplate genera PDF válido en approved y cancelled', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      final branch = _buildSarBranch();
      final fiscalPolicy = _buildHondurasFiscalPolicy();

      for (final status in [CreditNoteStatus.approved, CreditNoteStatus.cancelled]) {
        for (final type in [CreditNoteType.devolution, CreditNoteType.amount]) {
          final note = _buildSarCreditNote(status: status, type: type);
          final template = HondurasSarCreditNotePdfTemplate(
            creditNote: note,
            branch: branch,
            fiscalPolicy: fiscalPolicy,
          );

          final doc = await template.buildDocument();
          final bytes = await doc.save();

          expect(bytes, isNotEmpty);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        }
      }
    });

    test('generateHondurasSarCreditNoteTicketPdf genera PDF válido en mm58 y mm80 (approved y cancelled)', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      final branch = _buildSarBranch();
      final fiscalPolicy = _buildHondurasFiscalPolicy();

      for (final paperSize in [PaperSize.mm58, PaperSize.mm80]) {
        for (final status in [CreditNoteStatus.approved, CreditNoteStatus.cancelled]) {
          for (final type in [CreditNoteType.devolution, CreditNoteType.amount]) {
            final note = _buildSarCreditNote(status: status, type: type);
            final bytes = await generateHondurasSarCreditNoteTicketPdf(
              note,
              branch,
              paperSize: paperSize,
              extraRightMarginMm: 0,
              fiscalPolicy: fiscalPolicy,
            );

            expect(bytes, isNotEmpty);
            expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
          }
        }
      }
    });
  });
}
