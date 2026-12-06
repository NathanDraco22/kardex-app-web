import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:kardex_app_front/src/tools/cache/image_bytes_resolver.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_cash_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/user_cash_arqueo_print_entry.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/users_cash_arqueo_pdf_template.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Imprime el arqueo de un usuario en A4 mediante el diálogo del sistema.
Future<void> printUserCashArqueoPdf({
  required TotalsResult result,
  required UserInDb user,
  required BranchInDb branch,
  required DateTime date,
  required UserCashArqueoSummary summary,
  int? countedCash,
}) async {
  final template = UserCashArqueoPdfTemplate(
    result: result,
    user: user,
    branch: branch,
    date: date,
    summary: summary,
    countedCash: countedCash,
  );
  final document = await template.buildDocument();
  final bytes = await document.save();

  await Printing.layoutPdf(
    onLayout: (_) => bytes,
    name: buildUserCashArqueoFileName(user, date),
  );
}

/// Imprime el arqueo de un usuario en formato ticket térmico.
Future<bool> printUserCashArqueoTicket({
  required TotalsResult result,
  required UserInDb user,
  required BranchInDb branch,
  required DateTime date,
  required UserCashArqueoSummary summary,
  int? countedCash,
}) async {
  final paperSize = await PrintManager.getLocalPaperSize();
  final bytes = await generateUserCashArqueoTicketPdf(
    result: result,
    user: user,
    branch: branch,
    date: date,
    summary: summary,
    countedCash: countedCash,
    paperSize: paperSize,
  );

  return PrintManager.printPdf(
    bytes,
    name: buildUserCashArqueoFileName(user, date),
    paperSize: paperSize,
  );
}

/// Genera los bytes del ticket térmico del arqueo de un usuario.
Future<Uint8List> generateUserCashArqueoTicketPdf({
  required TotalsResult result,
  required UserInDb user,
  required BranchInDb branch,
  required DateTime date,
  required UserCashArqueoSummary summary,
  int? countedCash,
  PaperSize paperSize = PaperSize.mm80,
  double? extraRightMarginMm,
}) async {
  final fallbackFont = await TicketSettings.ticketFallbackFont();
  final pdf = pw.Document(
    theme: pw.ThemeData.withFont(fontFallback: [fallbackFont]),
  );
  final pageFormat = await PrintManager.getTicketPageFormat(
    paperSize,
    extraRightMarginMm: extraRightMarginMm,
  );

  final branchImage = await branch.resolveLogoBytes();
  final contentSize = TicketSettings.contentFontSize(paperSize);
  final titleSize = TicketSettings.titleFontSize(paperSize);
  final dateFormat = DateFormat('dd/MM/yyyy hh:mm a');
  final activeMovements = result.shiftCashMovements.where((movement) => !movement.isDeleted).toList();

  pw.Widget row(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: contentSize,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: pw.Text(label, style: style)),
        pw.SizedBox(width: 4),
        pw.Text(value, textAlign: pw.TextAlign.right, style: style),
      ],
    );
  }

  pw.Widget signature(String label) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(height: 0.5, color: PdfColors.grey700),
        pw.SizedBox(height: 3),
        pw.Text(
          label,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(fontSize: contentSize - 1),
        ),
      ],
    );
  }

  pdf.addPage(
    pw.Page(
      pageFormat: pageFormat,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          if (branchImage != null && branchImage.isNotEmpty)
            pw.Center(
              child: pw.Image(
                pw.MemoryImage(branchImage),
                height: TicketSettings.logoSize(paperSize),
                fit: pw.BoxFit.contain,
              ),
            ),
          pw.SizedBox(height: 4),
          pw.Text(
            branch.name.toUpperCase(),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: titleSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (branch.formattedRuc != null)
            pw.Text(
              branch.formattedRuc!,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: contentSize),
            ),
          pw.SizedBox(height: 4),
          pw.Text(
            'ARQUEO DE USUARIO',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: titleSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Divider(),
          row('Usuario:', user.username),
          pw.SizedBox(height: 2),
          row('Fecha:', dateFormat.format(date)),
          pw.Divider(),
          row(
            'Facturas contado (${summary.cashInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(summary.cashInvoicesTotal),
          ),
          pw.SizedBox(height: 2),
          row(
            'Abonos contado (${summary.cashReceiptsCount}):',
            NumberFormatter.convertToMoneyLike(summary.cashReceiptsTotal),
          ),
          pw.SizedBox(height: 2),
          if (summary.initialBalanceTotal > 0) ...[
            row(
              'Saldo inicial (${summary.initialBalanceCount}):',
              NumberFormatter.convertToMoneyLike(summary.initialBalanceTotal),
            ),
            pw.SizedBox(height: 2),
          ],
          row(
            'Entradas caja (${summary.cashInMovementsCount - summary.initialBalanceCount}):',
            NumberFormatter.convertToMoneyLike(summary.regularCashInMovementsTotal),
          ),
          pw.SizedBox(height: 2),
          row(
            'Salidas caja (${summary.cashOutMovementsCount}):',
            '-${NumberFormatter.convertToMoneyLike(summary.cashOutMovementsTotal)}',
          ),
          pw.SizedBox(height: 2),
          row(
            'Devoluciones (${summary.devolutionCount}):',
            '-${NumberFormatter.convertToMoneyLike(summary.devolutionTotal)}',
          ),
          pw.Divider(),
          row(
            'TOTAL DE EFECTIVO:',
            NumberFormatter.convertToMoneyLike(summary.netCash),
            bold: true,
          ),
          if (countedCash != null) ...[
            pw.SizedBox(height: 2),
            ...() {
              final reconciliation = UserCashArqueoPolicy.reconcileCash(
                expectedCash: summary.netCash,
                countedCash: countedCash,
              );
              final statusLabel = switch (reconciliation.status) {
                CashReconciliationStatus.exact => 'CUADRE EXACTO',
                CashReconciliationStatus.surplus =>
                  '+${NumberFormatter.convertToMoneyLike(reconciliation.difference)}',
                CashReconciliationStatus.shortage =>
                  '-${NumberFormatter.convertToMoneyLike(reconciliation.difference.abs())}',
              };
              return [
                row(
                  'Efectivo contado:',
                  NumberFormatter.convertToMoneyLike(reconciliation.countedCash),
                ),
                pw.SizedBox(height: 2),
                row('Cuadre:', statusLabel, bold: true),
              ];
            }(),
          ],
          pw.Divider(),
          row(
            'TOTAL TARJETAS (${summary.cardInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(summary.cardInvoicesTotal),
          ),
          pw.SizedBox(height: 2),
          row(
            'TOTAL TRANSFERENCIAS (${summary.transferInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(summary.transferInvoicesTotal),
          ),
          pw.Divider(),
          row(
            'TOTAL:',
            NumberFormatter.convertToMoneyLike(summary.totalGeneral),
            bold: true,
          ),
          pw.SizedBox(height: 4),
          row(
            'TOTAL DE CRÉDITOS (${summary.creditInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(summary.creditInvoicesTotal),
            bold: true,
          ),
          pw.SizedBox(height: 2),
          row(
            'Notas crédito (${summary.creditNoteCount}):',
            NumberFormatter.convertToMoneyLike(summary.creditNoteTotal),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            UserCashArqueoPolicy.informativePaymentsNote,
            style: pw.TextStyle(
              fontSize: contentSize - 1,
              color: PdfColors.grey700,
            ),
          ),
          if (activeMovements.isNotEmpty) ...[
            pw.Divider(),
            pw.Text(
              'MOVIMIENTOS DE CAJA',
              style: pw.TextStyle(
                fontSize: contentSize,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 3),
            ...activeMovements.map((movement) {
              final isIn = movement.type == CashMovementType.inMovement;
              final reason = movement.reason.isNotEmpty ? movement.reason : 'Sin motivo';
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    pw.Text(
                      '${DateTimeTool.formatHHmm(movement.createdAt)} '
                      '${movement.type.display}'
                      '${movement.docNumber.isNotEmpty ? ' #${movement.docNumber}' : ''}',
                      style: pw.TextStyle(
                        fontSize: contentSize,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      '$reason  ${isIn ? '+' : '-'}'
                      '${NumberFormatter.convertToMoneyLike(movement.amount)}',
                      style: pw.TextStyle(fontSize: contentSize),
                    ),
                  ],
                ),
              );
            }),
          ],
          pw.SizedBox(height: 14),
          pw.Divider(),
          pw.SizedBox(height: 10),
          signature('Cajero / Responsable'),
          pw.SizedBox(height: 14),
          signature('Supervisor / Recibido por'),
          pw.SizedBox(height: 10),
        ],
      ),
    ),
  );

  return pdf.save();
}

/// Nombre estándar del PDF de arqueo por usuario.
String buildUserCashArqueoFileName(UserInDb user, DateTime date) {
  final rawName = user.username.trim().isEmpty ? user.id : user.username.trim();
  final safeName = rawName.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
  final formattedDate = DateFormat('yyyyMMdd').format(date);

  return 'arqueo_usuario_${safeName}_$formattedDate.pdf';
}

/// Imprime el arqueo consolidado en A4 mediante el diálogo del sistema.
Future<void> printUsersCashArqueoPdf({
  required List<UserCashArqueoPrintEntry> entries,
  required UserCashArqueoSummary totalSummary,
  required BranchInDb branch,
  required DateTime date,
  required int errorCount,
}) async {
  final template = UsersCashArqueoPdfTemplate(
    entries: entries,
    totalSummary: totalSummary,
    branch: branch,
    date: date,
    errorCount: errorCount,
  );
  final document = await template.buildDocument();
  final bytes = await document.save();

  await Printing.layoutPdf(
    onLayout: (_) => bytes,
    name: buildUsersCashArqueoFileName(date),
  );
}

/// Imprime el arqueo consolidado en ticket térmico.
Future<bool> printUsersCashArqueoTicket({
  required List<UserCashArqueoPrintEntry> entries,
  required UserCashArqueoSummary totalSummary,
  required BranchInDb branch,
  required DateTime date,
  required int errorCount,
}) async {
  final paperSize = await PrintManager.getLocalPaperSize();
  final bytes = await generateUsersCashArqueoTicketPdf(
    entries: entries,
    totalSummary: totalSummary,
    branch: branch,
    date: date,
    errorCount: errorCount,
    paperSize: paperSize,
  );

  return PrintManager.printPdf(
    bytes,
    name: buildUsersCashArqueoFileName(date),
    paperSize: paperSize,
  );
}

/// Genera los bytes del ticket térmico del arqueo consolidado.
Future<Uint8List> generateUsersCashArqueoTicketPdf({
  required List<UserCashArqueoPrintEntry> entries,
  required UserCashArqueoSummary totalSummary,
  required BranchInDb branch,
  required DateTime date,
  required int errorCount,
  PaperSize paperSize = PaperSize.mm80,
  double? extraRightMarginMm,
}) async {
  final font = await TicketSettings.ticketFallbackFont();
  final pdf = pw.Document(
    theme: pw.ThemeData.withFont(
      base: font,
      bold: font,
      fontFallback: [font],
    ),
  );
  final pageFormat = await PrintManager.getTicketPageFormat(
    paperSize,
    extraRightMarginMm: extraRightMarginMm,
  );

  final branchImage = await branch.resolveLogoBytes();
  final contentSize = TicketSettings.contentFontSize(paperSize);
  final titleSize = TicketSettings.titleFontSize(paperSize);
  final dateFormat = DateFormat('dd/MM/yyyy hh:mm a');

  pw.Widget row(String label, String value, {bool bold = false}) {
    final style = pw.TextStyle(
      fontSize: contentSize,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: pw.Text(label, style: style)),
        pw.SizedBox(width: 4),
        pw.Text(value, textAlign: pw.TextAlign.right, style: style),
      ],
    );
  }

  pw.Widget signature(String label) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(height: 0.5, color: PdfColors.grey700),
        pw.SizedBox(height: 3),
        pw.Text(
          label,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(fontSize: contentSize - 1),
        ),
      ],
    );
  }

  pdf.addPage(
    pw.Page(
      pageFormat: pageFormat,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          if (branchImage != null && branchImage.isNotEmpty)
            pw.Center(
              child: pw.Image(
                pw.MemoryImage(branchImage),
                height: TicketSettings.logoSize(paperSize),
                fit: pw.BoxFit.contain,
              ),
            ),
          pw.SizedBox(height: 4),
          pw.Text(
            branch.name.toUpperCase(),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: titleSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (branch.formattedRuc != null)
            pw.Text(
              branch.formattedRuc!,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: contentSize),
            ),
          pw.SizedBox(height: 4),
          pw.Text(
            'ARQUEO DE USUARIOS',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: titleSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Divider(),
          row('Fecha:', dateFormat.format(date)),
          pw.SizedBox(height: 2),
          row('Usuarios:', '${entries.length}'),
          if (errorCount > 0) ...[
            pw.SizedBox(height: 2),
            row('Con error:', '$errorCount'),
          ],
          pw.Divider(),
          row(
            'Facturas contado (${totalSummary.cashInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(
              totalSummary.cashInvoicesTotal,
            ),
          ),
          pw.SizedBox(height: 2),
          row(
            'Abonos contado (${totalSummary.cashReceiptsCount}):',
            NumberFormatter.convertToMoneyLike(
              totalSummary.cashReceiptsTotal,
            ),
          ),
          pw.SizedBox(height: 2),
          if (totalSummary.initialBalanceTotal > 0) ...[
            row(
              'Saldo inicial (${totalSummary.initialBalanceCount}):',
              NumberFormatter.convertToMoneyLike(
                totalSummary.initialBalanceTotal,
              ),
            ),
            pw.SizedBox(height: 2),
          ],
          row(
            'Entradas caja (${totalSummary.cashInMovementsCount - totalSummary.initialBalanceCount}):',
            NumberFormatter.convertToMoneyLike(
              totalSummary.regularCashInMovementsTotal,
            ),
          ),
          pw.SizedBox(height: 2),
          row(
            'Salidas caja (${totalSummary.cashOutMovementsCount}):',
            '-${NumberFormatter.convertToMoneyLike(totalSummary.cashOutMovementsTotal)}',
          ),
          pw.SizedBox(height: 2),
          row(
            'Devoluciones (${totalSummary.devolutionCount}):',
            '-${NumberFormatter.convertToMoneyLike(totalSummary.devolutionTotal)}',
          ),
          pw.Divider(),
          row(
            'TOTAL DE EFECTIVO:',
            NumberFormatter.convertToMoneyLike(totalSummary.netCash),
            bold: true,
          ),
          pw.Divider(),
          row(
            'TOTAL TARJETAS (${totalSummary.cardInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(totalSummary.cardInvoicesTotal),
          ),
          pw.SizedBox(height: 2),
          row(
            'TOTAL TRANSFERENCIAS (${totalSummary.transferInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(totalSummary.transferInvoicesTotal),
          ),
          pw.Divider(),
          row(
            'TOTAL:',
            NumberFormatter.convertToMoneyLike(totalSummary.totalGeneral),
            bold: true,
          ),
          pw.SizedBox(height: 4),
          row(
            'TOTAL DE CRÉDITOS (${totalSummary.creditInvoicesCount}):',
            NumberFormatter.convertToMoneyLike(totalSummary.creditInvoicesTotal),
            bold: true,
          ),
          pw.SizedBox(height: 2),
          row(
            'Notas crédito (${totalSummary.creditNoteCount}):',
            NumberFormatter.convertToMoneyLike(totalSummary.creditNoteTotal),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            UserCashArqueoPolicy.informativePaymentsNote,
            style: pw.TextStyle(
              fontSize: contentSize - 1,
              color: PdfColors.grey700,
            ),
          ),
          if (entries.isNotEmpty) ...[
            pw.Divider(),
            pw.Text(
              'DETALLE POR USUARIO',
              style: pw.TextStyle(
                fontSize: contentSize,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 3),
            ...entries.map((entry) {
              final summary = entry.summary;
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    row(
                      entry.user.username,
                      NumberFormatter.convertToMoneyLike(summary.netCash),
                      bold: true,
                    ),
                    pw.Text(
                      'Entradas: +${NumberFormatter.convertToMoneyLike(summary.regularCashInMovementsTotal)}'
                      '  Salidas: -${NumberFormatter.convertToMoneyLike(summary.cashOutMovementsTotal)}',
                      style: pw.TextStyle(fontSize: contentSize - 1),
                    ),
                    if (summary.initialBalanceTotal > 0)
                      pw.Text(
                        'Saldo inicial: +${NumberFormatter.convertToMoneyLike(summary.initialBalanceTotal)}',
                        style: pw.TextStyle(fontSize: contentSize - 1),
                      ),
                    if (entry.countedCash != null) ...() {
                      final reconciliation = UserCashArqueoPolicy.reconcileCash(
                        expectedCash: summary.netCash,
                        countedCash: entry.countedCash!,
                      );
                      final statusLabel = switch (reconciliation.status) {
                        CashReconciliationStatus.exact => 'Cuadre exacto',
                        CashReconciliationStatus.surplus =>
                          '+${NumberFormatter.convertToMoneyLike(reconciliation.difference)}',
                        CashReconciliationStatus.shortage =>
                          '-${NumberFormatter.convertToMoneyLike(reconciliation.difference.abs())}',
                      };
                      return [
                        pw.Text(
                          'Contado: ${NumberFormatter.convertToMoneyLike(reconciliation.countedCash)}'
                          ' ($statusLabel)',
                          style: pw.TextStyle(
                            fontSize: contentSize - 1,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ];
                    }(),
                  ],
                ),
              );
            }),
          ],
          pw.SizedBox(height: 14),
          pw.Divider(),
          pw.SizedBox(height: 10),
          signature('Cajero / Responsable'),
          pw.SizedBox(height: 14),
          signature('Supervisor / Recibido por'),
          pw.SizedBox(height: 10),
        ],
      ),
    ),
  );

  return pdf.save();
}

/// Nombre estándar del PDF de arqueo consolidado.
String buildUsersCashArqueoFileName(DateTime date) {
  final formattedDate = DateFormat('yyyyMMdd').format(date);
  return 'arqueo_usuarios_$formattedDate.pdf';
}
