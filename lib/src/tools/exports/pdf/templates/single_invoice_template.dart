import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/invoices/invoice_pdf_template_factory.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/widgets.dart' as pw;

class SingleInvoiceTemplate implements PdfTemplate {
  final InvoiceInDb invoice;
  final BranchInDb branch;
  final InvoiceDisplayConfig? displayConfig;
  final FiscalPolicy? fiscalPolicy;
  final List<DevolutionInDb> devolutions;
  final List<CreditNoteInDb> creditNotes;

  SingleInvoiceTemplate({
    required this.invoice,
    required this.branch,
    this.displayConfig,
    this.fiscalPolicy,
    this.devolutions = const [],
    this.creditNotes = const [],
  });

  @override
  Future<pw.Document> buildDocument() {
    return InvoicePdfTemplateFactory.create(
      invoice: invoice,
      branch: branch,
      displayConfig: displayConfig,
      fiscalPolicy: fiscalPolicy,
      devolutions: devolutions,
      creditNotes: creditNotes,
    ).buildDocument();
  }
}
