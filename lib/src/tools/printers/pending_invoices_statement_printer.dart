import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:kardex_app_front/src/tools/cache/image_bytes_resolver.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Imprime el estado de cuenta en formato ticket térmico (58 mm u 80 mm).
Future<bool> printPendingInvoicesStatementTicket({
  required ClientInDb client,
  required List<InvoiceInDb> invoices,
  required List<DevolutionInDb> devolutions,
  required List<CreditNoteInDb> creditNotes,
  BranchInDb? branch,
  PaperSize? paperSize,
}) async {
  final resolvedSize = paperSize ?? await PrintManager.getLocalPaperSize();
  final bytes = await generateTicketPdfFromStatement(
    client: client,
    branch: branch,
    invoices: invoices,
    devolutions: devolutions,
    creditNotes: creditNotes,
    paperSize: resolvedSize,
  );
  return PrintManager.printPdf(
    bytes,
    name: 'estado_cuenta_${client.name}_ticket.pdf',
    paperSize: resolvedSize,
  );
}

/// Comparte el PDF en formato ticket térmico del estado de cuenta.
Future<bool> sharePendingInvoicesStatementTicket({
  required ClientInDb client,
  required List<InvoiceInDb> invoices,
  required List<DevolutionInDb> devolutions,
  required List<CreditNoteInDb> creditNotes,
  BranchInDb? branch,
  PaperSize? paperSize,
}) async {
  final resolvedSize = paperSize ?? await PrintManager.getLocalPaperSize();
  final bytes = await generateTicketPdfFromStatement(
    client: client,
    branch: branch,
    invoices: invoices,
    devolutions: devolutions,
    creditNotes: creditNotes,
    paperSize: resolvedSize,
  );
  return Printing.sharePdf(
    bytes: bytes,
    filename: 'estado_cuenta_${client.name}_ticket.pdf',
  );
}

/// Genera los bytes PDF de una versión ticket minimizada del estado de cuenta.
Future<Uint8List> generateTicketPdfFromStatement({
  required ClientInDb client,
  required List<InvoiceInDb> invoices,
  required List<DevolutionInDb> devolutions,
  required List<CreditNoteInDb> creditNotes,
  BranchInDb? branch,
  PaperSize paperSize = PaperSize.mm80,
  double? extraRightMarginMm,
}) async {
  final pdf = pw.Document();
  final pageFormat = await PrintManager.getTicketPageFormat(
    paperSize,
    extraRightMarginMm: extraRightMarginMm,
  );

  final branchImage = await branch?.resolveLogoBytes();
  final logoSize = TicketSettings.logoSize(paperSize);
  final fontSize = TicketSettings.contentFontSize(paperSize);
  final subFontSize = fontSize - 1.0;
  final generatedAt = DateTime.now();

  final totalInvoices = invoices.fold<int>(
    0,
    (sum, inv) => sum + inv.totalRemaining,
  );
  final totalDevolutions = devolutions
      .where((d) => d.status == DevolutionStatus.confirmed)
      .fold<int>(0, (sum, d) => sum + d.total);
  final totalCreditNotes = creditNotes.fold<int>(
    0,
    (sum, cn) => sum + cn.total,
  );
  final rawNet = totalInvoices - totalDevolutions - totalCreditNotes;
  final netTotal = rawNet > 0 ? rawNet : 0;

  pdf.addPage(
    pw.Page(
      pageFormat: pageFormat,
      theme: pw.ThemeData(
        defaultTextStyle: pw.TextStyle(
          font: await TicketSettings.ticketFont(paperSize),
          fontBold: await TicketSettings.ticketFontBold(paperSize),
          fontFallback: [await TicketSettings.ticketFallbackFont()],
        ),
      ),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            if (branchImage != null && branchImage.isNotEmpty)
              pw.Align(
                alignment: pw.Alignment.center,
                child: pw.Image(
                  pw.MemoryImage(branchImage),
                  width: logoSize,
                  height: logoSize,
                ),
              ),
            pw.Text(
              branch?.name ?? 'KARDEX APP',
              style: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 11,
              ),
              textAlign: pw.TextAlign.center,
            ),
            if (branch != null && branch.phone.isNotEmpty)
              pw.Text(
                'Telf: ${branch.phone}',
                style: pw.TextStyle(fontSize: subFontSize),
                textAlign: pw.TextAlign.center,
              ),
            pw.SizedBox(height: 3),
            pw.Text(
              'ESTADO DE CUENTA',
              style: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              textAlign: pw.TextAlign.center,
            ),
            pw.Text(
              DateFormat('dd/MM/yyyy hh:mm a').format(generatedAt),
              style: pw.TextStyle(fontSize: subFontSize),
              textAlign: pw.TextAlign.center,
            ),
            pw.Divider(color: PdfColors.grey700, height: 8),
            pw.Text(
              'Cliente: ${client.name}',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: fontSize,
              ),
            ),
            if (client.cardId != null && client.cardId!.isNotEmpty)
              pw.Text(
                'ID: ${client.cardId}',
                style: pw.TextStyle(fontSize: subFontSize),
              ),
            pw.Divider(color: PdfColors.grey700, height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Factura / Fecha',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: subFontSize,
                  ),
                ),
                pw.Text(
                  'Saldo',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: subFontSize,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 3),
            ...invoices.map((inv) {
              final devTotal = devolutions
                  .where(
                    (d) =>
                        d.originalInvoiceId == inv.id &&
                        d.status == DevolutionStatus.confirmed,
                  )
                  .fold<int>(0, (sum, d) => sum + d.total);
              final cnTotal = creditNotes
                  .where(
                    (cn) =>
                        cn.invoiceId == inv.id ||
                        (cn.invoiceDocNumber.isNotEmpty &&
                            cn.invoiceDocNumber == inv.docNumber),
                  )
                  .fold<int>(0, (sum, c) => sum + c.total);
              final discounts = devTotal + cnTotal;
              final remaining = inv.totalRemaining - discounts;

              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            '#${inv.docNumber} (${DateFormat('dd/MM/yy').format(inv.createdAt)})',
                            style: pw.TextStyle(fontSize: fontSize),
                          ),
                        ),
                        pw.Text(
                          NumberFormatter.convertToMoneyLike(remaining),
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: fontSize,
                          ),
                        ),
                      ],
                    ),
                    pw.Text(
                      discounts > 0
                          ? 'Fact:${NumberFormatter.convertToMoneyLike(inv.total)} Abon:${NumberFormatter.convertToMoneyLike(inv.amountPaid)} Fav:-${NumberFormatter.convertToMoneyLike(discounts)}'
                          : 'Fact:${NumberFormatter.convertToMoneyLike(inv.total)} Abon:${NumberFormatter.convertToMoneyLike(inv.amountPaid)}',
                      style: pw.TextStyle(
                        fontSize: subFontSize,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.Divider(color: PdfColors.grey800, height: 10),
            _buildSummaryRow(
              'Subtotal (${invoices.length}):',
              NumberFormatter.convertToMoneyLike(totalInvoices),
              fontSize: fontSize,
            ),
            if (totalDevolutions > 0)
              _buildSummaryRow(
                'Devoluciones:',
                '-${NumberFormatter.convertToMoneyLike(totalDevolutions)}',
                fontSize: fontSize,
              ),
            if (totalCreditNotes > 0)
              _buildSummaryRow(
                'Notas Crédito:',
                '-${NumberFormatter.convertToMoneyLike(totalCreditNotes)}',
                fontSize: fontSize,
              ),
            pw.SizedBox(height: 3),
            _buildSummaryRow(
              'NETO A PAGAR:',
              NumberFormatter.convertToMoneyLike(netTotal),
              fontSize: fontSize + 1.5,
              bold: true,
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              'Comprobante informativo de saldo',
              style: pw.TextStyle(fontSize: subFontSize),
              textAlign: pw.TextAlign.center,
            ),
          ],
        );
      },
    ),
  );

  return pdf.save();
}

pw.Widget _buildSummaryRow(
  String label,
  String value, {
  required double fontSize,
  bool bold = false,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}
