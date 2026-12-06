import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/invoice_pdf_template_factory.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/standard_invoice_pdf_template.dart';
import 'package:kardex_app_front/src/tools/printers/invoice_templates/invoice_ticket_template_factory.dart';
import 'package:kardex_business/kardex_business.dart';

void main() {
  group('Fiscal Fase 0 - AppSettingModel & FiscalSettings', () {
    test('defaults de AppSettingModel.defaults.fiscal', () {
      final fiscal = AppSettingModel.defaults.fiscal;

      expect(fiscal.enabled, isFalse);
      expect(fiscal.country, FiscalCountry.none);
      expect(fiscal.regime, FiscalRegime.none);
      expect(fiscal.pricesIncludeTax, isTrue);
      expect(fiscal.props, isEmpty);
    });

    test('deserialización legacy de AppSettingModel.fromJson sin campo fiscal', () {
      final model = AppSettingModel.fromJson({
        'id': 'Default',
        'useOrders': true,
        'roundUpInvoiceTotals': true,
        'createdAt': 1700000000000,
      });

      expect(model.fiscal.enabled, isFalse);
      expect(model.fiscal.country, FiscalCountry.none);
      expect(model.fiscal.regime, FiscalRegime.none);
      expect(model.fiscal.pricesIncludeTax, isTrue);
      expect(model.fiscal.props, isEmpty);
    });
  });

  group('Fiscal Fase 0 - Retrocompatibilidad de modelos legacy', () {
    test('SaleItem.fromJson sin campos fiscales', () {
      final item = SaleItem.fromJson({
        'product': {
          'id': 'prod-1',
          'name': 'Producto Legacy',
          'unitName': 'Unidad',
          'brandName': 'Marca',
          'tags': <String>[],
          'productType': 'inventory',
        },
        'selectedPrice': 1,
        'quantity': 2,
        'cost': 5000,
        'price': 8000,
        'subTotal': 16000,
        'total': 16000,
      });

      expect(item.taxCategory, TaxCategory.taxed);
      expect(item.taxRate, 0.0);
      expect(item.fiscalProps, isEmpty);
    });

    test('InvoiceInDb.fromJson sin campos fiscales', () {
      final invoice = InvoiceInDb.fromJson({
        'id': 'inv-1',
        'branchId': 'branch-1',
        'clientId': 'client-1',
        'clientInfo': {
          'name': 'Cliente Legacy',
          'group': 'General',
        },
        'docNumber': 'FAC-0001',
        'saleItems': [
          {
            'product': {
              'id': 'prod-1',
              'name': 'Producto Legacy',
              'unitName': 'Unidad',
              'brandName': 'Marca',
              'tags': <String>[],
              'productType': 'inventory',
            },
            'selectedPrice': 1,
            'quantity': 1,
            'cost': 5000,
            'price': 8000,
            'subTotal': 8000,
            'total': 8000,
          },
        ],
        'status': 'paid',
        'paymentType': 'cash',
        'bankReference': '',
        'totalCost': 5000,
        'total': 8000,
        'createdAt': 1700000000000,
        'createdBy': {'id': 'user-1', 'name': 'Cajero'},
      });

      expect(invoice.fiscalData, isNull);
      expect(invoice.clientInfo.fiscalProps, isEmpty);
      expect(invoice.saleItems.single.taxCategory, TaxCategory.taxed);
      expect(invoice.saleItems.single.taxRate, 0.0);
      expect(invoice.saleItems.single.fiscalProps, isEmpty);
    });

    test('ClientInfo.fromJson sin fiscalProps', () {
      final clientInfo = ClientInfo.fromJson({
        'name': 'Cliente Legacy',
        'group': 'General',
      });

      expect(clientInfo.fiscalProps, isEmpty);
    });

    test('ClientInDb.fromJson sin fiscalProps', () {
      final client = ClientInDb.fromJson({
        'id': 'client-1',
        'name': 'Cliente Legacy',
        'createdAt': 1700000000000,
      });

      expect(client.fiscalProps, isEmpty);
    });

    test('ProductInDb.fromJson sin campos fiscales', () {
      final product = ProductInDb.fromJson({
        'id': 'prod-1',
        'name': 'Producto Legacy',
        'unitName': 'Unidad',
        'categoryName': 'General',
        'tags': <String>[],
        'hasIva': false,
        'productType': 'inventory',
        'createdAt': 1700000000000,
      });

      expect(product.taxCategory, ProductTaxCategory.taxed);
      expect(product.customTaxRate, isNull);
      expect(product.fiscalProps, isEmpty);
    });

    test('ProductTaxCategory.tryFromApi hace fallback seguro a taxed para exonerated', () {
      expect(ProductTaxCategory.tryFromApi('exonerated'), ProductTaxCategory.taxed);
      expect(ProductTaxCategory.tryFromApi('unknown'), ProductTaxCategory.taxed);
      expect(ProductTaxCategory.tryFromApi(null), ProductTaxCategory.taxed);
      expect(ProductTaxCategory.tryFromApi('exempt'), ProductTaxCategory.exempt);
      expect(ProductTaxCategory.tryFromApi('nonSubject'), ProductTaxCategory.nonSubject);
      expect(ProductTaxCategory.tryFromApi('zeroRate'), ProductTaxCategory.zeroRate);
    });
  });

  group('Fiscal Fase 0 - AppSettingsPolicy', () {
    test('useFiscal es true y roundUpInvoiceTotals es false cuando fiscal está activo', () {
      const settings = AppSettingModel(
        id: 'Default',
        roundUpInvoiceTotals: true,
        fiscal: FiscalSettings(
          enabled: true,
          country: FiscalCountry.hn,
          regime: FiscalRegime.hondurasSar,
        ),
        createdAt: 0,
      );
      const policy = AppSettingsPolicy(settings);

      expect(policy.useFiscal, isTrue);
      expect(policy.roundUpInvoiceTotals, isFalse);
    });
  });

  group('Fiscal Fase 0 - FiscalInvoiceTemplatePolicy.resolve', () {
    test('factura histórica sin fiscalData usa plantilla standard aunque el régimen esté activo', () {
      const hondurasPolicy = FiscalInvoiceTemplatePolicy(
        FiscalPolicy(
          FiscalSettings(
            enabled: true,
            country: FiscalCountry.hn,
            regime: FiscalRegime.hondurasSar,
          ),
        ),
      );
      const svPolicy = FiscalInvoiceTemplatePolicy(
        FiscalPolicy(
          FiscalSettings(
            enabled: true,
            country: FiscalCountry.sv,
            regime: FiscalRegime.elSalvadorDte,
          ),
        ),
      );

      final hnDecision = hondurasPolicy.resolve(null, isPreview: false);
      final svDecision = svPolicy.resolve(null, isPreview: false);

      expect(hnDecision.kind, InvoiceTemplateKind.standard);
      expect(svDecision.kind, InvoiceTemplateKind.standard);
    });

    test('factura hondurasSar reimpresa bajo régimen elSalvadorDte respeta hondurasSar', () {
      const activeSvPolicy = FiscalInvoiceTemplatePolicy(
        FiscalPolicy(
          FiscalSettings(
            enabled: true,
            country: FiscalCountry.sv,
            regime: FiscalRegime.elSalvadorDte,
          ),
        ),
      );
      const invoiceFiscalData = InvoiceFiscalData(
        country: 'HN',
        regime: 'hondurasSar',
        fiscalStatus: FiscalStatus.issued,
      );

      final decision = activeSvPolicy.resolve(invoiceFiscalData);

      expect(decision.kind, InvoiceTemplateKind.hondurasSar);
      expect(decision.requiresCaiBlock, isTrue);
      expect(decision.requiresAmountInWords, isTrue);
    });

    test('factura elSalvadorDte con documentType 03 resuelve elSalvadorDteCcf', () {
      const policy = FiscalInvoiceTemplatePolicy(FiscalPolicy());
      const invoiceFiscalData = InvoiceFiscalData(
        country: 'SV',
        regime: 'elSalvadorDte',
        documentType: '03',
        fiscalStatus: FiscalStatus.issued,
      );

      final decision = policy.resolve(invoiceFiscalData);

      expect(decision.kind, InvoiceTemplateKind.elSalvadorDteCcf);
      expect(decision.requiresQrCode, isTrue);
      expect(decision.requiresJsonAttachment, isTrue);
    });

    test('factura elSalvadorDte con documentType 01 resuelve elSalvadorDteFactura', () {
      const policy = FiscalInvoiceTemplatePolicy(FiscalPolicy());
      const invoiceFiscalData = InvoiceFiscalData(
        country: 'SV',
        regime: 'elSalvadorDte',
        documentType: '01',
        fiscalStatus: FiscalStatus.issued,
      );

      final decision = policy.resolve(invoiceFiscalData);

      expect(decision.kind, InvoiceTemplateKind.elSalvadorDteFactura);
    });

    test('vista previa sin fiscalData con régimen activo hondurasSar resuelve hondurasSar', () {
      const policy = FiscalInvoiceTemplatePolicy(
        FiscalPolicy(
          FiscalSettings(
            enabled: true,
            country: FiscalCountry.hn,
            regime: FiscalRegime.hondurasSar,
          ),
        ),
      );

      final decision = policy.resolve(null, isPreview: true);

      expect(decision.kind, InvoiceTemplateKind.hondurasSar);
    });
  });

  group('Fiscal Fase 0 - InvoicePdfTemplateFactory', () {
    test('create retorna instancia de StandardInvoicePdfTemplate', () {
      final invoice = InvoiceInDb(
        id: 'inv-1',
        branchId: 'branch-1',
        clientId: 'client-1',
        clientInfo: ClientInfo(name: 'Cliente', group: 'General'),
        docNumber: 'FAC-0001',
        saleItems: const [],
        status: InvoiceStatus.paid,
        paymentType: PaymentType.cash,
        bankReference: '',
        totalCost: 0,
        total: 0,
        createdAt: DateTime(2026, 1, 1),
        createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
      );
      final branch = BranchInDb(
        id: 'branch-1',
        name: 'Sucursal Principal',
        idCard: '08011999123456',
        address: 'Calle Principal',
        email: 'sucursal@example.com',
        phone: '2222-0000',
        createdAt: DateTime(2026, 1, 1),
      );

      final template = InvoicePdfTemplateFactory.create(
        invoice: invoice,
        branch: branch,
      );

      expect(template, isA<StandardInvoicePdfTemplate>());
    });
  });

  group('Fiscal Fase 0 - Round-trip JSON y omisión de campos vacíos', () {
    test('FiscalTaxBreakdown round-trip toJson/fromJson', () {
      const breakdown = FiscalTaxBreakdown(
        taxLines: [
          FiscalTaxLine(rate: 0.15, baseAmount: 10000, taxAmount: 1500),
          FiscalTaxLine(rate: 0.18, baseAmount: 5000, taxAmount: 900),
        ],
        exemptAmount: 200,
        exoneratedAmount: 300,
        nonSubjectAmount: 400,
        zeroRateAmount: 500,
        totalTax: 2400,
        withheldTax: 100,
        perceivedTax: 50,
      );

      final roundTrip = FiscalTaxBreakdown.fromJson(breakdown.toJson());

      expect(roundTrip.taxLines, equals(breakdown.taxLines));
      expect(roundTrip.exemptAmount, 200);
      expect(roundTrip.exoneratedAmount, 300);
      expect(roundTrip.nonSubjectAmount, 400);
      expect(roundTrip.zeroRateAmount, 500);
      expect(roundTrip.totalTax, 2400);
      expect(roundTrip.withheldTax, 100);
      expect(roundTrip.perceivedTax, 50);
    });

    test('InvoiceFiscalData round-trip toJson/fromJson', () {
      const fiscalData = InvoiceFiscalData(
        country: 'HN',
        regime: 'hondurasSar',
        documentType: '01',
        fiscalStatus: FiscalStatus.issued,
        fiscalNumber: '000-001-01-00000042',
        currencyCode: 'HNL',
        exchangeRateAtIssue: 24.85,
        taxBreakdown: FiscalTaxBreakdown(
          taxLines: [
            FiscalTaxLine(rate: 0.15, baseAmount: 10000, taxAmount: 1500),
          ],
          totalTax: 1500,
        ),
        props: {'cai': 'CAI-123456'},
      );

      final roundTrip = InvoiceFiscalData.fromJson(fiscalData.toJson());

      expect(roundTrip.country, 'HN');
      expect(roundTrip.regime, 'hondurasSar');
      expect(roundTrip.documentType, '01');
      expect(roundTrip.fiscalStatus, FiscalStatus.issued);
      expect(roundTrip.fiscalNumber, '000-001-01-00000042');
      expect(roundTrip.currencyCode, 'HNL');
      expect(roundTrip.exchangeRateAtIssue, 24.85);
      expect(roundTrip.taxBreakdown.taxLines, equals(fiscalData.taxBreakdown.taxLines));
      expect(roundTrip.taxBreakdown.totalTax, 1500);
      expect(roundTrip.props, equals({'cai': 'CAI-123456'}));
    });

    test('FiscalSettings round-trip toJson/fromJson', () {
      const settings = FiscalSettings(
        enabled: true,
        country: FiscalCountry.hn,
        regime: FiscalRegime.hondurasSar,
        pricesIncludeTax: false,
        props: {'rtn': '08011999123456'},
      );

      final roundTrip = FiscalSettings.fromJson(settings.toJson());

      expect(roundTrip.enabled, isTrue);
      expect(roundTrip.country, FiscalCountry.hn);
      expect(roundTrip.regime, FiscalRegime.hondurasSar);
      expect(roundTrip.pricesIncludeTax, isFalse);
      expect(roundTrip.props, equals({'rtn': '08011999123456'}));
    });

    test('UpdateFiscalSettings serializa solo campos no nulos y hace round-trip a FiscalSettings', () {
      const emptyUpdate = UpdateFiscalSettings();
      expect(emptyUpdate.isEmpty, isTrue);
      expect(emptyUpdate.toJson(), isEmpty);

      const partialUpdate = UpdateFiscalSettings(
        enabled: true,
        country: FiscalCountry.sv,
        regime: FiscalRegime.elSalvadorDte,
        pricesIncludeTax: false,
        props: {'nit': '0614-010190-101-1'},
      );
      final json = partialUpdate.toJson();
      final parsed = FiscalSettings.fromJson(json);

      expect(partialUpdate.isEmpty, isFalse);
      expect(json['country'], 'SV');
      expect(json['regime'], 'elSalvadorDte');
      expect(parsed.enabled, isTrue);
      expect(parsed.country, FiscalCountry.sv);
      expect(parsed.regime, FiscalRegime.elSalvadorDte);
      expect(parsed.pricesIncludeTax, isFalse);
      expect(parsed.props, equals({'nit': '0614-010190-101-1'}));
    });

    test('SaleItem, ClientInfo, BaseClient, BaseProduct omiten fiscalProps vacío y BaseInvoice omite fiscalData null', () {
      final saleItem = SaleItem(
        product: ProductItem(
          id: 'prod-1',
          name: 'Producto Test',
          unitName: 'Unidad',
        ),
        selectedPrice: 1,
        quantity: 1,
        cost: 500,
        price: 1000,
        subTotal: 1000,
        total: 1000,
      );
      final clientInfo = ClientInfo(name: 'Cliente', group: 'General');
      final baseClient = BaseClient(name: 'Cliente Base');
      final baseProduct = BaseProduct(
        name: 'Producto Base',
        unitName: 'Unidad',
        categoryName: 'General',
        tags: const [],
        hasIva: false,
      );
      final baseInvoice = BaseInvoice(
        branchId: 'branch-1',
        clientId: 'client-1',
        clientInfo: clientInfo,
        docNumber: 'FAC-0001',
        saleItems: [saleItem],
        status: InvoiceStatus.paid,
        paymentType: PaymentType.cash,
        bankReference: '',
        totalCost: 500,
        total: 1000,
        createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
      );

      expect(saleItem.toJson().containsKey('fiscalProps'), isFalse);
      expect(clientInfo.toJson().containsKey('fiscalProps'), isFalse);
      expect(baseClient.toJson().containsKey('fiscalProps'), isFalse);
      expect(baseProduct.toJson().containsKey('fiscalProps'), isFalse);
      expect(baseInvoice.toJson().containsKey('fiscalData'), isFalse);
    });
  });

  group('Fiscal Fase 0 - InvoiceTicketTemplateFactory', () {
    test('generate produce bytes PDF válidos para una factura estándar', () async {
      TestWidgetsFlutterBinding.ensureInitialized();

      final invoice = InvoiceInDb(
        id: 'inv-1',
        branchId: 'branch-1',
        clientId: 'client-1',
        clientInfo: ClientInfo(name: 'Cliente', group: 'General'),
        docNumber: 'FAC-0001',
        saleItems: [
          SaleItem(
            product: ProductItem(
              id: 'prod-1',
              name: 'Producto Estándar',
              unitName: 'Unidad',
            ),
            selectedPrice: 1,
            quantity: 2,
            cost: 5000,
            price: 8000,
            subTotal: 16000,
            total: 16000,
          ),
        ],
        status: InvoiceStatus.paid,
        paymentType: PaymentType.cash,
        bankReference: '',
        totalCost: 10000,
        total: 16000,
        createdAt: DateTime(2026, 1, 1),
        createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
      );
      final branch = BranchInDb(
        id: 'branch-1',
        name: 'Sucursal Principal',
        idCard: '08011999123456',
        address: 'Calle Principal',
        email: 'sucursal@example.com',
        phone: '2222-0000',
        createdAt: DateTime(2026, 1, 1),
      );

      final bytes = await InvoiceTicketTemplateFactory.generate(
        invoice,
        branch,
        extraRightMarginMm: 0,
      );

      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });
}
