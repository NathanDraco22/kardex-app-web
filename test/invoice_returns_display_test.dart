import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/adapters.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/single_invoice_template.dart';
import 'package:kardex_app_front/src/tools/printers/invoice_printer.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/invoice_viewer.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

BranchInDb _buildBranch() {
  return BranchInDb(
    id: 'branch-1',
    name: 'Sucursal Central',
    idCard: 'J0310000000001',
    address: 'Av. Principal #100',
    email: 'sucursal@example.com',
    phone: '8888-8888',
    createdAt: DateTime(2026, 1, 1),
  );
}

InvoiceInDb _buildInvoice({InvoiceFiscalData? fiscalData}) {
  final now = DateTime(2026, 12, 9, 10, 30);
  return InvoiceInDb(
    id: 'inv-1',
    branchId: 'branch-1',
    clientId: 'client-1',
    clientInfo: ClientInfo(
      name: 'Cliente Demo',
      group: 'General',
      phone: '7777-7777',
      address: 'Dirección Demo',
    ),
    docNumber: 'F-0001',
    saleItems: [
      SaleItem(
        product: ProductItem(
          id: 'p-1',
          name: 'Producto A',
          unitName: 'Unidad',
        ),
        selectedPrice: 1,
        quantity: 200,
        bonQuantity: 0,
        cost: 50,
        price: 150,
        subTotal: 30000,
        total: 30000,
        conversionFactor: 100,
        selectedUnitName: 'Unidad',
        standardUnitName: 'Unidad',
        standardUnitFactor: 100,
      ),
    ],
    status: InvoiceStatus.paid,
    paymentType: PaymentType.cash,
    bankReference: '',
    totalCost: 10000,
    total: 30000,
    createdAt: now,
    createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
    fiscalData: fiscalData,
  );
}

DevolutionInDb _buildDevolution({
  required String id,
  required String docNumber,
  required DevolutionStatus status,
  required int total,
}) {
  return DevolutionInDb(
    id: id,
    branchId: 'branch-1',
    clientId: 'client-1',
    clientInfo: ClientInfo(name: 'Cliente Demo', group: 'General'),
    docNumber: docNumber,
    originalInvoiceId: 'inv-1',
    originalInvoiceDocNumber: 'F-0001',
    returnedItems: const [],
    description: 'Devolución prueba',
    status: status,
    totalCost: 0,
    total: total,
    createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
    createdAt: DateTime(2026, 12, 9, 11, 0),
  );
}

CreditNoteInDb _buildCreditNote({
  required String id,
  required String docNumber,
  required CreditNoteStatus status,
  required int total,
}) {
  return CreditNoteInDb(
    id: id,
    branchId: 'branch-1',
    clientId: 'client-1',
    clientInfo: ClientInfo(name: 'Cliente Demo', group: 'General'),
    docNumber: docNumber,
    originalInvoiceId: 'inv-1',
    originalInvoiceDocNumber: 'F-0001',
    type: CreditNoteType.amount,
    description: 'Ajuste',
    status: status,
    amount: total,
    createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
    createdAt: DateTime(2026, 12, 9, 11, 30),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('invoice_returns_display_test_');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    BaseInvoice.configureDisplayConfigResolver(null);
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('AppSettingModel & AppSettingsPolicy showInvoiceReturns', () {
    test('defaults to false and propagates to InvoiceDisplayConfig', () {
      const defaults = AppSettingModel(id: 'Default', createdAt: 1700000000000);
      expect(defaults.showInvoiceReturns, isFalse);
      expect(const AppSettingsPolicy(defaults).showInvoiceReturns, isFalse);
      expect(
        const AppSettingsPolicy(defaults).invoiceDisplayConfig.showReturns,
        isFalse,
      );

      final enabled = defaults.copyWith(showInvoiceReturns: true);
      expect(enabled.showInvoiceReturns, isTrue);
      expect(AppSettingsPolicy(enabled).showInvoiceReturns, isTrue);
      expect(
        AppSettingsPolicy(enabled).invoiceDisplayConfig.showReturns,
        isTrue,
      );

      const update = UpdateAppSetting(showInvoiceReturns: true);
      expect(update.toJson(), {'showInvoiceReturns': true});
    });
  });

  group('InvoiceReturnsSummaryPolicy', () {
    test('counts only confirmed/applied devolutions and approved/confirmed credit notes', () {
      final summary = InvoiceReturnsSummaryPolicy.compute(
        invoiceTotal: 30000,
        devolutions: [
          _buildDevolution(
            id: 'd-1',
            docNumber: 'DEV-01',
            status: DevolutionStatus.confirmed,
            total: 5000,
          ),
          _buildDevolution(
            id: 'd-2',
            docNumber: 'DEV-02',
            status: DevolutionStatus.applied,
            total: 2500,
          ),
          _buildDevolution(
            id: 'd-3',
            docNumber: 'DEV-03',
            status: DevolutionStatus.open,
            total: 4000,
          ),
          _buildDevolution(
            id: 'd-4',
            docNumber: 'DEV-04',
            status: DevolutionStatus.cancelled,
            total: 3000,
          ),
        ],
        creditNotes: [
          _buildCreditNote(
            id: 'cn-1',
            docNumber: 'NC-01',
            status: CreditNoteStatus.approved,
            total: 3000,
          ),
          _buildCreditNote(
            id: 'cn-2',
            docNumber: 'NC-02',
            status: CreditNoteStatus.confirmed,
            total: 1500,
          ),
          _buildCreditNote(
            id: 'cn-3',
            docNumber: 'NC-03',
            status: CreditNoteStatus.emitted,
            total: 2000,
          ),
          _buildCreditNote(
            id: 'cn-4',
            docNumber: 'NC-04',
            status: CreditNoteStatus.rejected,
            total: 1000,
          ),
        ],
      );

      expect(summary.confirmedDevolutions.length, 2);
      expect(summary.confirmedDevolutionsTotal, 7500);
      expect(summary.pendingDevolutions.length, 1);
      expect(summary.approvedCreditNotes.length, 2);
      expect(summary.creditNotesTotal, 4500);
      expect(summary.pendingApprovalCreditNotes.length, 1);
      expect(summary.netInvoiceTotal, 18000);
      expect(summary.hasConfirmedReturns, isTrue);
    });

    test('clamps netInvoiceTotal at 0 when returns exceed invoice total', () {
      final summary = InvoiceReturnsSummaryPolicy.compute(
        invoiceTotal: 10000,
        devolutions: [
          _buildDevolution(
            id: 'd-1',
            docNumber: 'DEV-01',
            status: DevolutionStatus.confirmed,
            total: 15000,
          ),
        ],
      );

      expect(summary.netInvoiceTotal, 0);
    });

    test('computeItemStatuses distinguishes full, partial, indexed and legacy returns', () {
      SaleItem makeSaleItem({
        required String productId,
        required String name,
        required int quantity,
        int? invoiceItemIndex,
      }) {
        return SaleItem(
          product: ProductItem(id: productId, name: name, unitName: 'Unidad'),
          selectedPrice: 1,
          quantity: quantity,
          bonQuantity: 0,
          cost: 50,
          price: 150,
          subTotal: 150 * (quantity ~/ 100),
          total: 150 * (quantity ~/ 100),
          conversionFactor: 100,
          selectedUnitName: 'Unidad',
          standardUnitName: 'Unidad',
          standardUnitFactor: 100,
          invoiceItemIndex: invoiceItemIndex,
        );
      }

      final invoiceItems = [
        makeSaleItem(productId: 'p-1', name: 'Prod A', quantity: 200),
        makeSaleItem(productId: 'p-1', name: 'Prod A', quantity: 300),
        makeSaleItem(productId: 'p-2', name: 'Prod B', quantity: 200),
      ];

      final dev = DevolutionInDb(
        id: 'd-1',
        branchId: 'branch-1',
        clientId: 'client-1',
        clientInfo: ClientInfo(name: 'Cliente Demo', group: 'General'),
        docNumber: 'DEV-01',
        originalInvoiceId: 'inv-1',
        originalInvoiceDocNumber: 'F-0001',
        returnedItems: [
          // Con invoiceItemIndex apunta específicamente a la línea 1 (300 -> 100 parcial)
          makeSaleItem(
            productId: 'p-1',
            name: 'Prod A',
            quantity: 100,
            invoiceItemIndex: 1,
          ),
          // Sin invoiceItemIndex hace fallback secuencial sobre p-2 (200 -> total)
          makeSaleItem(productId: 'p-2', name: 'Prod B', quantity: 200),
        ],
        description: 'Dev',
        status: DevolutionStatus.confirmed,
        totalCost: 0,
        total: 450,
        createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
        createdAt: DateTime(2026, 12, 9, 11, 0),
      );

      final cnDev = CreditNoteInDb(
        id: 'cn-dev',
        branchId: 'branch-1',
        clientId: 'client-1',
        clientInfo: ClientInfo(name: 'Cliente Demo', group: 'General'),
        docNumber: 'NC-DEV-1',
        originalInvoiceId: 'inv-1',
        originalInvoiceDocNumber: 'F-0001',
        type: CreditNoteType.devolution,
        returnedItems: [
          makeSaleItem(
            productId: 'p-1',
            name: 'Prod A',
            quantity: 200,
            invoiceItemIndex: 0,
          ),
        ],
        description: 'NC por devolución',
        status: CreditNoteStatus.approved,
        amount: 300,
        createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
        createdAt: DateTime(2026, 12, 9, 11, 30),
      );

      final statuses = InvoiceReturnsSummaryPolicy.computeItemStatuses(
        saleItems: invoiceItems,
        confirmedDevolutions: [dev],
        approvedCreditNotes: [cnDev],
      );

      expect(statuses.length, 3);
      expect(statuses[0].kind, InvoiceItemReturnKind.full);
      expect(statuses[1].kind, InvoiceItemReturnKind.partial);
      expect(statuses[1].formattedReturnedQuantity, '1');
      expect(statuses[2].kind, InvoiceItemReturnKind.full);
    });
  });

  group('Standard invoice PDF A4 and Thermal Ticket with returns', () {
    test('renders returns block when showReturns is true and omits when false', () async {
      final branch = _buildBranch();
      final invoice = _buildInvoice();
      final devolutions = [
        _buildDevolution(
          id: 'd-1',
          docNumber: 'DEV-01',
          status: DevolutionStatus.confirmed,
          total: 5000,
        ),
      ];
      final creditNotes = [
        _buildCreditNote(
          id: 'cn-1',
          docNumber: 'NC-01',
          status: CreditNoteStatus.approved,
          total: 2500,
        ),
      ];

      final a4Without = await (await SingleInvoiceTemplate(
        invoice: invoice,
        branch: branch,
        displayConfig: const InvoiceDisplayConfig(showReturns: false),
        devolutions: devolutions,
        creditNotes: creditNotes,
      ).buildDocument()).save();

      final a4With = await (await SingleInvoiceTemplate(
        invoice: invoice,
        branch: branch,
        displayConfig: const InvoiceDisplayConfig(showReturns: true),
        devolutions: devolutions,
        creditNotes: creditNotes,
      ).buildDocument()).save();

      expect(a4Without, isNotEmpty);
      expect(a4With, isNotEmpty);
      expect(a4With.length, greaterThan(a4Without.length));

      for (final size in const [PaperSize.mm58, PaperSize.mm80]) {
        final ticketWithout = await generateTicketPdfFromInvoice(
          invoice,
          branch,
          paperSize: size,
          displayConfig: const InvoiceDisplayConfig(showReturns: false),
          devolutions: devolutions,
          creditNotes: creditNotes,
        );
        final ticketWith = await generateTicketPdfFromInvoice(
          invoice,
          branch,
          paperSize: size,
          displayConfig: const InvoiceDisplayConfig(showReturns: true),
          devolutions: devolutions,
          creditNotes: creditNotes,
        );

        expect(ticketWithout, isNotEmpty);
        expect(ticketWith, isNotEmpty);
        expect(ticketWith.length, greaterThan(ticketWithout.length));
      }
    });
  });

  group('InvoiceViewerContent returned items visual indicators', () {
    testWidgets('strikes through full returns and labels partial returns without strike', (
      tester,
    ) async {
      final branch = _buildBranch();
      final invoice = InvoiceInDb(
        id: 'inv-1',
        branchId: 'branch-1',
        clientId: 'client-1',
        clientInfo: ClientInfo(name: 'Cliente Demo', group: 'General'),
        docNumber: 'F-0001',
        saleItems: [
          SaleItem(
            product: ProductItem(id: 'p-1', name: 'Producto Total', unitName: 'Unidad'),
            selectedPrice: 1,
            quantity: 200,
            bonQuantity: 0,
            cost: 50,
            price: 150,
            subTotal: 300,
            total: 300,
            conversionFactor: 100,
            selectedUnitName: 'Unidad',
            standardUnitName: 'Unidad',
            standardUnitFactor: 100,
          ),
          SaleItem(
            product: ProductItem(id: 'p-2', name: 'Producto Parcial', unitName: 'Unidad'),
            selectedPrice: 1,
            quantity: 300,
            bonQuantity: 0,
            cost: 50,
            price: 150,
            subTotal: 450,
            total: 450,
            conversionFactor: 100,
            selectedUnitName: 'Unidad',
            standardUnitName: 'Unidad',
            standardUnitFactor: 100,
          ),
        ],
        status: InvoiceStatus.paid,
        paymentType: PaymentType.cash,
        bankReference: '',
        totalCost: 250,
        total: 750,
        createdAt: DateTime(2026, 12, 9, 10, 0),
        createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
      );

      final dev = DevolutionInDb(
        id: 'd-1',
        branchId: 'branch-1',
        clientId: 'client-1',
        clientInfo: ClientInfo(name: 'Cliente Demo', group: 'General'),
        docNumber: 'DEV-01',
        originalInvoiceId: 'inv-1',
        originalInvoiceDocNumber: 'F-0001',
        returnedItems: [
          SaleItem(
            product: ProductItem(id: 'p-1', name: 'Producto Total', unitName: 'Unidad'),
            selectedPrice: 1,
            quantity: 200,
            bonQuantity: 0,
            cost: 50,
            price: 150,
            subTotal: 300,
            total: 300,
            conversionFactor: 100,
            selectedUnitName: 'Unidad',
            standardUnitName: 'Unidad',
            standardUnitFactor: 100,
            invoiceItemIndex: 0,
          ),
          SaleItem(
            product: ProductItem(id: 'p-2', name: 'Producto Parcial', unitName: 'Unidad'),
            selectedPrice: 1,
            quantity: 100,
            bonQuantity: 0,
            cost: 50,
            price: 150,
            subTotal: 150,
            total: 150,
            conversionFactor: 100,
            selectedUnitName: 'Unidad',
            standardUnitName: 'Unidad',
            standardUnitFactor: 100,
            invoiceItemIndex: 1,
          ),
        ],
        description: 'Devolución',
        status: DevolutionStatus.confirmed,
        totalCost: 150,
        total: 450,
        createdBy: const UserInfo(id: 'user-1', name: 'Cajero'),
        createdAt: DateTime(2026, 12, 9, 11, 0),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InvoiceViewerContent(
              invoice: invoice,
              branch: branch,
              devolutions: [dev],
            ),
          ),
        ),
      );

      expect(find.text('Devuelto'), findsOneWidget);
      expect(find.text('Devuelto parcial: 1 Unidad'), findsOneWidget);

      final fullText = tester.widget<Text>(find.text('Producto Total'));
      expect(fullText.style?.decoration, TextDecoration.lineThrough);

      final partialText = tester.widget<Text>(find.text('Producto Parcial'));
      expect(partialText.style?.decoration, isNot(TextDecoration.lineThrough));
    });
  });
}
