import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/honduras_sar_invoice_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/standard_invoice_pdf_template.dart';
import 'package:kardex_business/kardex_business.dart';

class InvoicePdfTemplateFactory {
  const InvoicePdfTemplateFactory._();

  static PdfTemplate create({
    required InvoiceInDb invoice,
    required BranchInDb branch,
    InvoiceDisplayConfig? displayConfig,
    FiscalPolicy? fiscalPolicy,
    List<DevolutionInDb> devolutions = const [],
    List<CreditNoteInDb> creditNotes = const [],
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
          devolutions: devolutions,
          creditNotes: creditNotes,
        );
      case InvoiceTemplateKind.hondurasSar:
        return HondurasSarInvoicePdfTemplate(
          invoice: invoice,
          branch: branch,
          displayConfig: displayConfig,
          fiscalPolicy: fiscalPolicy,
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
