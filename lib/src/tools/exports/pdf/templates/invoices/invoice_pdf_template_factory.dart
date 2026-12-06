import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/standard_invoice_pdf_template.dart';
import 'package:kardex_business/kardex_business.dart';

class InvoicePdfTemplateFactory {
  const InvoicePdfTemplateFactory._();

  static PdfTemplate create({
    required InvoiceInDb invoice,
    required BranchInDb branch,
    InvoiceDisplayConfig? displayConfig,
    FiscalPolicy? fiscalPolicy,
    bool isPreview = false,
  }) {
    final decision = FiscalInvoiceTemplatePolicy(
      fiscalPolicy ?? const FiscalPolicy(),
    ).resolve(invoice.fiscalData, isPreview: isPreview);

    switch (decision.kind) {
      case InvoiceTemplateKind.standard:
        return StandardInvoicePdfTemplate(
          invoice: invoice,
          branch: branch,
          displayConfig: displayConfig,
        );
      case InvoiceTemplateKind.hondurasSar:
        // TODO(Fase 1): Implementar HondurasSarInvoicePdfTemplate.
        return StandardInvoicePdfTemplate(
          invoice: invoice,
          branch: branch,
          displayConfig: displayConfig,
        );
      case InvoiceTemplateKind.elSalvadorDteFactura:
      case InvoiceTemplateKind.elSalvadorDteCcf:
        // TODO(Fase 2): Implementar ElSalvadorDteInvoicePdfTemplate.
        return StandardInvoicePdfTemplate(
          invoice: invoice,
          branch: branch,
          displayConfig: displayConfig,
        );
    }
  }
}
