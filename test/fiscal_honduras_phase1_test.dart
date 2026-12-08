import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/honduras_sar_invoice_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/invoice_pdf_template_factory.dart';
import 'package:kardex_app_front/src/tools/printers/invoice_templates/invoice_ticket_template_factory.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_business/kardex_business.dart';

SaleItem _buildSaleItem({
  required String id,
  required String name,
  required int price,
  int quantity = 1,
  int totalDiscount = 0,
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
    totalDiscount: totalDiscount,
    total: subTotal - totalDiscount,
    taxCategory: taxCategory,
    taxRate: taxRate,
  );
}

InvoiceInDb _buildSarInvoice({
  InvoiceStatus status = InvoiceStatus.paid,
  FiscalTaxBreakdown? breakdown,
  HondurasBuyerType buyerType = HondurasBuyerType.finalConsumer,
  HondurasBuyerIdType buyerIdType = HondurasBuyerIdType.none,
  String buyerIdNumber = '',
  String clientName = 'CONSUMIDOR FINAL',
}) {
  final items = [
    _buildSaleItem(
      id: 'prod-1',
      name: 'Producto Gravado 15%',
      price: 10000,
      quantity: 1,
      taxCategory: TaxCategory.taxed,
      taxRate: 15.0,
    ),
    _buildSaleItem(
      id: 'prod-2',
      name: 'Producto Exento',
      price: 5000,
      quantity: 1,
      taxCategory: TaxCategory.exempt,
      taxRate: 0.0,
    ),
  ];

  final effectiveBreakdown =
      breakdown ??
      const FiscalTaxBreakdown(
        taxLines: [
          FiscalTaxLine(rate: 15.0, baseAmount: 10000, taxAmount: 1500),
        ],
        exemptAmount: 5000,
        totalTax: 1500,
      );

  final sarProps = HondurasSarProps(
    cai: '254F8A-123456-7890AB-CDEF01-234567-89',
    authorizedRangeStart: '000-001-01-00000001',
    authorizedRangeEnd: '000-001-01-00001000',
    emissionDeadline: '2026-12-31',
    buyerType: buyerType,
    buyerIdType: buyerIdType,
    buyerIdNumber: buyerIdNumber,
  );

  return InvoiceInDb(
    id: 'inv-hn-1',
    branchId: 'branch-1',
    clientId: 'client-1',
    clientInfo: ClientInfo(
      name: clientName,
      group: 'General',
      cardId: buyerIdNumber.isEmpty ? null : buyerIdNumber,
    ),
    docNumber: '000-001-01-00000042',
    saleItems: items,
    status: status,
    paymentType: PaymentType.cash,
    bankReference: '',
    totalCost: 7500,
    total: 16500,
    createdAt: DateTime(2026, 6, 1, 10, 30),
    createdBy: const UserInfo(id: 'user-1', name: 'Cajero SAR'),
    fiscalData: InvoiceFiscalData(
      country: 'HN',
      regime: 'hondurasSar',
      documentType: '01',
      fiscalStatus: status == InvoiceStatus.cancelled
          ? FiscalStatus.invalidated
          : FiscalStatus.issued,
      fiscalNumber: '000-001-01-00000042',
      currencyCode: 'HNL',
      taxBreakdown: effectiveBreakdown,
      props: sarProps.toMap(),
    ),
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
  group('Honduras SAR - AmountToWordsEsHn.format', () {
    test('formatea 0, unidad, miles con centavos y millón exacto', () {
      expect(AmountToWordsEsHn.format(0), 'CERO LEMPIRAS CON 00/100');
      expect(AmountToWordsEsHn.format(100), 'UN LEMPIRA CON 00/100');
      expect(
        AmountToWordsEsHn.format(125050),
        'MIL DOSCIENTOS CINCUENTA LEMPIRAS CON 50/100',
      );
      expect(
        AmountToWordsEsHn.format(100000000),
        'UN MILLON DE LEMPIRAS CON 00/100',
      );
    });
  });

  group('Honduras SAR - HondurasSarTaxPolicy', () {
    test('Caso 1: Base L 250.00 al 15% (pricesIncludeTax: false)', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: false);
      final items = [
        _buildSaleItem(
          id: 'p1',
          name: 'Producto Gravado',
          price: 25000,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
      ];

      final result = policy.calculateBreakdown(items);

      expect(result.breakdown.taxLines, hasLength(1));
      expect(result.breakdown.taxLines.single.rate, 15.0);
      expect(result.breakdown.taxLines.single.baseAmount, 25000);
      expect(result.breakdown.taxLines.single.taxAmount, 3750);
      expect(result.breakdown.totalTax, 3750);
      expect(result.lineIvas, equals([3750]));
    });

    test('Caso 2: Mixta 15% + 18% + Exento (pricesIncludeTax: false)', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: false);
      final items = [
        _buildSaleItem(
          id: 'p1',
          name: 'Gravado 15%',
          price: 10000,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
        _buildSaleItem(
          id: 'p2',
          name: 'Gravado 18%',
          price: 10000,
          taxCategory: TaxCategory.taxed,
          taxRate: 18.0,
        ),
        _buildSaleItem(
          id: 'p3',
          name: 'Exento',
          price: 5000,
          taxCategory: TaxCategory.exempt,
          taxRate: 0.0,
        ),
      ];

      final result = policy.calculateBreakdown(items);
      final line15 = result.breakdown.taxLines.firstWhere(
        (l) => l.rate == 15.0,
      );
      final line18 = result.breakdown.taxLines.firstWhere(
        (l) => l.rate == 18.0,
      );

      expect(line15.baseAmount, 10000);
      expect(line15.taxAmount, 1500);
      expect(line18.baseAmount, 10000);
      expect(line18.taxAmount, 1800);
      expect(result.breakdown.exemptAmount, 5000);
      expect(result.breakdown.totalTax, 3300);
      expect(result.lineIvas, equals([1500, 1800, 0]));
    });

    test('Caso 3: Precio incluido L 115.00 al 15% (pricesIncludeTax: true)', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: true);
      final items = [
        _buildSaleItem(
          id: 'p1',
          name: 'Producto Incluido',
          price: 11500,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
      ];

      final result = policy.calculateBreakdown(items);

      expect(result.breakdown.taxLines, hasLength(1));
      expect(result.breakdown.taxLines.single.baseAmount, 10000);
      expect(result.breakdown.taxLines.single.taxAmount, 1500);
      expect(result.breakdown.totalTax, 1500);
      expect(result.lineIvas, equals([1500]));
    });

    test('Caso 4: Redondeo half-up (art. 9 Ley ISV): 10 -> 2, 3 -> 0', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: false);

      final result10 = policy.calculateBreakdown([
        _buildSaleItem(
          id: 'p10',
          name: 'Centavos 10',
          price: 10,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
      ]);
      final result3 = policy.calculateBreakdown([
        _buildSaleItem(
          id: 'p3',
          name: 'Centavos 3',
          price: 3,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
      ]);

      expect(result10.breakdown.totalTax, 2);
      expect(result10.lineIvas, equals([2]));
      expect(result3.breakdown.totalTax, 0);
      expect(result3.lineIvas, equals([0]));
    });

    test('Caso 5: Prorrateo determinístico de invoiceDiscount entre líneas mixtas', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: false);
      final items = [
        _buildSaleItem(
          id: 'p1',
          name: 'Gravado 15%',
          price: 10000,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
        _buildSaleItem(
          id: 'p2',
          name: 'Gravado 18%',
          price: 6000,
          taxCategory: TaxCategory.taxed,
          taxRate: 18.0,
        ),
        _buildSaleItem(
          id: 'p3',
          name: 'Exento',
          price: 3000,
          taxCategory: TaxCategory.exempt,
          taxRate: 0.0,
        ),
      ];
      const invoiceDiscount = 1000;
      const totalNet = 10000 + 6000 + 3000;

      final firstRun = policy.calculateBreakdown(
        items,
        invoiceDiscount: invoiceDiscount,
      );
      final secondRun = policy.calculateBreakdown(
        items,
        invoiceDiscount: invoiceDiscount,
      );

      final sumBasesAndExempt =
          firstRun.breakdown.taxLines.fold<int>(
            0,
            (sum, line) => sum + line.baseAmount,
          ) +
          firstRun.breakdown.exemptAmount +
          firstRun.breakdown.exoneratedAmount +
          firstRun.breakdown.nonSubjectAmount +
          firstRun.breakdown.zeroRateAmount;

      expect(sumBasesAndExempt, totalNet - invoiceDiscount);
      expect(
        firstRun.lineIvas.fold<int>(0, (sum, v) => sum + v),
        firstRun.breakdown.totalTax,
      );
      expect(firstRun.lineIvas, equals(secondRun.lineIvas));
      expect(
        firstRun.breakdown.totalTax,
        equals(secondRun.breakdown.totalTax),
      );
      expect(
        firstRun.breakdown.exemptAmount,
        equals(secondRun.breakdown.exemptAmount),
      );
    });

    test('Caso 6: Venta exonerada (isExonerated: true) -> ISV 0, exoneratedAmount > 0', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: false);
      final items = [
        _buildSaleItem(
          id: 'p1',
          name: 'Producto Gravado Exonerado',
          price: 20000,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
      ];

      final result = policy.calculateBreakdown(items, isExonerated: true);

      expect(result.breakdown.totalTax, 0);
      expect(result.breakdown.taxLines, isEmpty);
      expect(result.breakdown.exoneratedAmount, 20000);
      expect(result.lineIvas, equals([0]));
    });

    test('Caso 7: Tasa cero (TaxCategory.zeroRate) -> ISV 0, zeroRateAmount > 0', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: false);
      final items = [
        _buildSaleItem(
          id: 'p1',
          name: 'Producto Tasa Cero',
          price: 15000,
          taxCategory: TaxCategory.zeroRate,
          taxRate: 0.0,
        ),
      ];

      final result = policy.calculateBreakdown(items);

      expect(result.breakdown.totalTax, 0);
      expect(result.breakdown.taxLines, isEmpty);
      expect(result.breakdown.zeroRateAmount, 15000);
      expect(result.lineIvas, equals([0]));
    });
  });

  group('Honduras SAR - HondurasSarValidationPolicy.validateBuyer', () {
    test('consumidor final == 1000000 permitido sin ID', () {
      final result = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.finalConsumer,
        totalCents: 1000000,
        buyerName: 'CONSUMIDOR FINAL',
      );

      expect(result.allowed, isTrue);
    });

    test('consumidor final > 1000000 rechazado sin nombre real o sin documento, permitido con nombre + dni + número', () {
      final noRealName = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.finalConsumer,
        totalCents: 1000001,
        buyerName: 'CONSUMIDOR FINAL',
        buyerIdType: HondurasBuyerIdType.dni,
        buyerIdNumber: '0801199012345',
      );
      expect(noRealName.allowed, isFalse);

      final noDocType = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.finalConsumer,
        totalCents: 1000001,
        buyerName: 'Juan Pérez',
        buyerIdType: HondurasBuyerIdType.none,
        buyerIdNumber: '0801199012345',
      );
      expect(noDocType.allowed, isFalse);

      final noDocNumber = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.finalConsumer,
        totalCents: 1000001,
        buyerName: 'Juan Pérez',
        buyerIdType: HondurasBuyerIdType.dni,
        buyerIdNumber: '',
      );
      expect(noDocNumber.allowed, isFalse);

      final valid = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.finalConsumer,
        totalCents: 1000001,
        buyerName: 'Juan Pérez',
        buyerIdType: HondurasBuyerIdType.dni,
        buyerIdNumber: '0801199012345',
      );
      expect(valid.allowed, isTrue);
    });

    test('taxpayer rechazado si RTN no tiene 14 dígitos, permitido con 14 dígitos', () {
      final invalidShort = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.taxpayer,
        totalCents: 5000,
        buyerName: 'Empresa S.A.',
        buyerIdType: HondurasBuyerIdType.rtn,
        buyerIdNumber: '0801199912345',
      );
      expect(invalidShort.allowed, isFalse);

      final invalidLetters = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.taxpayer,
        totalCents: 5000,
        buyerName: 'Empresa S.A.',
        buyerIdType: HondurasBuyerIdType.rtn,
        buyerIdNumber: '0801199912345A',
      );
      expect(invalidLetters.allowed, isFalse);

      final valid = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.taxpayer,
        totalCents: 5000,
        buyerName: 'Empresa S.A.',
        buyerIdType: HondurasBuyerIdType.rtn,
        buyerIdNumber: '08011999123456',
      );
      expect(valid.allowed, isTrue);
    });

    test('exonerated rechazado sin respaldos, permitido con al menos uno', () {
      final withoutSupport = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.exonerated,
        totalCents: 5000,
        buyerName: 'Fundación Ejemplo',
      );
      expect(withoutSupport.allowed, isFalse);

      final withOrder = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.exonerated,
        totalCents: 5000,
        buyerName: 'Fundación Ejemplo',
        buyerIdNumber: '08019999000011',
        exemptPurchaseOrder: 'OC-2026-001',
      );
      expect(withOrder.allowed, isTrue);

      final withRegistry = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.exonerated,
        totalCents: 5000,
        buyerName: 'Fundación Ejemplo',
        buyerIdNumber: '08019999000011',
        exoneratedRegistry: 'REG-EXO-100',
      );
      expect(withRegistry.allowed, isTrue);

      final withSag = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.exonerated,
        totalCents: 5000,
        buyerName: 'Fundación Ejemplo',
        buyerIdNumber: '08019999000011',
        sagRegistry: 'SAG-9988',
      );
      expect(withSag.allowed, isTrue);
    });

    test('exonerated rechaza nombre genérico (CONSUMIDOR FINAL / SIN CLIENTE) y RTN/ID vacío', () {
      final consumerFinal = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.exonerated,
        totalCents: 5000,
        buyerName: 'CONSUMIDOR FINAL',
        buyerIdNumber: '08019999000011',
        exemptPurchaseOrder: 'OC-2026-001',
      );
      expect(consumerFinal.allowed, isFalse);

      final noClient = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.exonerated,
        totalCents: 5000,
        buyerName: 'Sin Cliente',
        buyerIdNumber: '08019999000011',
        exemptPurchaseOrder: 'OC-2026-001',
      );
      expect(noClient.allowed, isFalse);

      final emptyId = HondurasSarValidationPolicy.validateBuyer(
        buyerType: HondurasBuyerType.exonerated,
        totalCents: 5000,
        buyerName: 'Fundación Ejemplo',
        buyerIdNumber: '   ',
        exemptPurchaseOrder: 'OC-2026-001',
      );
      expect(emptyId.allowed, isFalse);
    });
  });

  group('Honduras SAR - HondurasSarTaxPolicy.projectTotalCents', () {
    test('proyecta total sumando ISV cuando pricesIncludeTax es false y omite ISV si isExonerated es true', () {
      const policy = HondurasSarTaxPolicy(pricesIncludeTax: false);
      final items = [
        _buildSaleItem(
          id: 'p1',
          name: 'Gravado 15%',
          price: 10000,
          quantity: 1,
          taxCategory: TaxCategory.taxed,
          taxRate: 15.0,
        ),
        _buildSaleItem(
          id: 'p2',
          name: 'Exento',
          price: 5000,
          quantity: 1,
          taxCategory: TaxCategory.exempt,
          taxRate: 0.0,
        ),
      ];

      expect(policy.projectTotalCents(items), 16500);
      expect(policy.projectTotalCents(items, isExonerated: true), 15000);

      const includedPolicy = HondurasSarTaxPolicy(pricesIncludeTax: true);
      expect(includedPolicy.projectTotalCents(items), 15000);
    });
  });

  group('Honduras SAR - Templates PDF A4 y Ticket 58mm / 80mm', () {
    test('InvoicePdfTemplateFactory.create retorna HondurasSarInvoicePdfTemplate y genera PDF válido (paid y cancelled)', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      final branch = _buildSarBranch();
      final fiscalPolicy = _buildHondurasFiscalPolicy();

      for (final status in [InvoiceStatus.paid, InvoiceStatus.cancelled]) {
        final invoice = _buildSarInvoice(status: status);
        final template = InvoicePdfTemplateFactory.create(
          invoice: invoice,
          branch: branch,
          fiscalPolicy: fiscalPolicy,
        );

        expect(template, isA<HondurasSarInvoicePdfTemplate>());

        final doc = await template.buildDocument();
        final bytes = await doc.save();

        expect(bytes, isNotEmpty);
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      }
    });

    test('InvoiceTicketTemplateFactory.generate genera PDF válido en mm58 y mm80 (paid y cancelled)', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      final branch = _buildSarBranch();
      final fiscalPolicy = _buildHondurasFiscalPolicy();

      for (final paperSize in [PaperSize.mm58, PaperSize.mm80]) {
        for (final status in [InvoiceStatus.paid, InvoiceStatus.cancelled]) {
          final invoice = _buildSarInvoice(status: status);
          final bytes = await InvoiceTicketTemplateFactory.generate(
            invoice,
            branch,
            paperSize: paperSize,
            extraRightMarginMm: 0,
            fiscalPolicy: fiscalPolicy,
          );

          expect(bytes, isNotEmpty);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        }
      }
    });
  });
}
