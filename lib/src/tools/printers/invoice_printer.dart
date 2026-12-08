import 'package:flutter/foundation.dart';
import 'package:kardex_app_front/src/tools/printers/invoice_templates/invoice_ticket_template_factory.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:printing/printing.dart';

Future<bool> printInvoice(
  InvoiceInDb invoice,
  BranchInDb branch, {
  PaperSize paperSize = PaperSize.mm80,
  InvoiceDisplayConfig? displayConfig,
  FiscalPolicy? fiscalPolicy,
}) async {
  final bytes = await generateTicketPdfFromInvoice(
    invoice,
    branch,
    paperSize: paperSize,
    displayConfig: displayConfig,
    fiscalPolicy: fiscalPolicy,
  );
  return await PrintManager.printPdf(
    bytes,
    name: 'factura_${invoice.docNumber}.pdf',
    paperSize: paperSize,
  );
}

Future<bool> shareInvoice(
  InvoiceInDb invoice,
  BranchInDb branch, {
  PaperSize paperSize = PaperSize.mm80,
  InvoiceDisplayConfig? displayConfig,
  FiscalPolicy? fiscalPolicy,
}) async {
  final bytes = await generateTicketPdfFromInvoice(
    invoice,
    branch,
    paperSize: paperSize,
    displayConfig: displayConfig,
    fiscalPolicy: fiscalPolicy,
  );
  return await Printing.sharePdf(
    bytes: bytes,
    filename: 'factura_${invoice.docNumber}.pdf',
  );
}

Future<Uint8List> generateTicketPdfFromInvoice(
  InvoiceInDb invoice,
  BranchInDb branch, {
  PaperSize paperSize = PaperSize.mm80,
  double? extraRightMarginMm,
  InvoiceDisplayConfig? displayConfig,
  FiscalPolicy? fiscalPolicy,
}) {
  return InvoiceTicketTemplateFactory.generate(
    invoice,
    branch,
    paperSize: paperSize,
    extraRightMarginMm: extraRightMarginMm,
    displayConfig: displayConfig,
    fiscalPolicy: fiscalPolicy,
  );
}
