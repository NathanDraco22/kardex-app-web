import 'package:flutter/foundation.dart';
import 'package:kardex_app_front/src/tools/printers/invoice_templates/standard_invoice_ticket_template.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_business/kardex_business.dart';

class InvoiceTicketTemplateFactory {
  const InvoiceTicketTemplateFactory._();

  static Future<Uint8List> generate(
    InvoiceInDb invoice,
    BranchInDb branch, {
    PaperSize paperSize = PaperSize.mm80,
    double? extraRightMarginMm,
    InvoiceDisplayConfig? displayConfig,
    FiscalPolicy? fiscalPolicy,
    bool isPreview = false,
  }) {
    final decision = FiscalInvoiceTemplatePolicy(
      fiscalPolicy ?? const FiscalPolicy(),
    ).resolve(invoice.fiscalData, isPreview: isPreview);

    switch (decision.kind) {
      case InvoiceTemplateKind.standard:
        return generateStandardInvoiceTicketPdf(
          invoice,
          branch,
          paperSize: paperSize,
          extraRightMarginMm: extraRightMarginMm,
          displayConfig: displayConfig,
        );
      case InvoiceTemplateKind.hondurasSar:
        // TODO(Fase 1): Implementar generateHondurasSarInvoiceTicketPdf.
        return generateStandardInvoiceTicketPdf(
          invoice,
          branch,
          paperSize: paperSize,
          extraRightMarginMm: extraRightMarginMm,
          displayConfig: displayConfig,
        );
      case InvoiceTemplateKind.elSalvadorDteFactura:
      case InvoiceTemplateKind.elSalvadorDteCcf:
        // TODO(Fase 2): Implementar generateElSalvadorDteInvoiceTicketPdf.
        return generateStandardInvoiceTicketPdf(
          invoice,
          branch,
          paperSize: paperSize,
          extraRightMarginMm: extraRightMarginMm,
          displayConfig: displayConfig,
        );
    }
  }
}
