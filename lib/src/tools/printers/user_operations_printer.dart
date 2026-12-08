import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/bank_breakdown_helper.dart';
import 'package:kardex_app_front/src/tools/cache/image_bytes_resolver.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Imprime el arqueo y resultados por usuario en formato ticket térmico.
Future<bool> printUserOperationsTicket({
  required TotalsResult result,
  required BranchInDb branch,
  UserInDb? user,
  DateTime? date,
  int? countedCash,
}) async {
  final paperSize = await PrintManager.getLocalPaperSize();
  final bytes = await generateUserOperationsTicketPdf(
    result: result,
    branch: branch,
    user: user,
    date: date,
    countedCash: countedCash,
    paperSize: paperSize,
  );

  return PrintManager.printPdf(
    bytes,
    name: buildUserOperationsFileName(user, date),
    paperSize: paperSize,
  );
}

/// Genera los bytes del ticket térmico para Arqueo y Resultados por Usuario.
Future<Uint8List> generateUserOperationsTicketPdf({
  required TotalsResult result,
  required BranchInDb branch,
  UserInDb? user,
  DateTime? date,
  int? countedCash,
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
  final targetDate = date ?? DateTime.now();
  final userName = user != null ? user.username : 'Todos los Usuarios';

  final activeInvoices = result.detailInvoices.where((inv) => !inv.isCancelled).toList();
  final activeReceipts = result.detailReceipts.where((rec) => !rec.isCancelled).toList();
  final cashInvoices = activeInvoices.where((inv) => inv.paymentType == PaymentType.cash).toList();
  final cashReceipts = activeReceipts.where((rec) => rec.paymentMethod == PaymentMethod.cash).toList();
  final activeMovements = result.shiftCashMovements.where((m) => !m.isDeleted).toList();

  final cashInvoicesTotal = cashInvoices.fold<int>(0, (prev, inv) => prev + inv.total);
  final cashReceiptsTotal = cashReceipts.fold<int>(0, (prev, rec) => prev + rec.total);
  final openingMovements = CashMovementPolicy.openingBalanceMovements(activeMovements);
  final regularMovementList = CashMovementPolicy.regularMovements(activeMovements);
  final cashInMovements = regularMovementList
      .where((m) => m.type == CashMovementType.inMovement)
      .toList();
  final cashOutMovements = regularMovementList
      .where((m) => m.type == CashMovementType.outMovement)
      .toList();
  final initialBalanceTotal = CashMovementPolicy.openingBalanceTotal(activeMovements);
  final cashInTotal = cashInMovements.fold<int>(0, (prev, m) => prev + m.amount);
  final cashOutTotal = cashOutMovements.fold<int>(0, (prev, m) => prev + m.amount);
  final devolutionTotal = result.devolutionTotal;
  final netCash = cashInvoicesTotal +
      cashReceiptsTotal +
      initialBalanceTotal +
      cashInTotal -
      cashOutTotal -
      devolutionTotal;

  final cardInvoices = activeInvoices.where((inv) => inv.paymentType == PaymentType.card).toList();
  final cardReceipts = activeReceipts.where((rec) => rec.paymentMethod == PaymentMethod.card).toList();
  final cardCount = cardInvoices.length + cardReceipts.length;
  final cardTotal =
      cardInvoices.fold<int>(0, (prev, inv) => prev + inv.total) +
      cardReceipts.fold<int>(0, (prev, rec) => prev + rec.total);

  final transferInvoices = activeInvoices.where((inv) => inv.paymentType == PaymentType.transfer).toList();
  final transferReceipts = activeReceipts.where((rec) => rec.paymentMethod == PaymentMethod.transfer).toList();
  final transferCount = transferInvoices.length + transferReceipts.length;
  final transferTotal =
      transferInvoices.fold<int>(0, (prev, inv) => prev + inv.total) +
      transferReceipts.fold<int>(0, (prev, rec) => prev + rec.total);

  final creditInvoices = activeInvoices.where((inv) => inv.paymentType == PaymentType.credit).toList();
  final creditTotal = creditInvoices.fold<int>(0, (prev, inv) => prev + inv.total);
  final totalGeneral = netCash + cardTotal + transferTotal;

  final useBankAccounts = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>().policy.useBankAccounts
      : false;
  final cardByBank = groupBankPayments([
    ...cardInvoices.map(
      (inv) => (
        bankAccountSnapshot: inv.bankAccountSnapshot,
        bankReference: inv.bankReference,
        amount: inv.total,
      ),
    ),
    ...cardReceipts.map(
      (rec) => (
        bankAccountSnapshot: rec.bankAccountSnapshot,
        bankReference: rec.bankReference,
        amount: rec.total,
      ),
    ),
  ], useBankAccounts: useBankAccounts);
  final transferByBank = groupBankPayments([
    ...transferInvoices.map(
      (inv) => (
        bankAccountSnapshot: inv.bankAccountSnapshot,
        bankReference: inv.bankReference,
        amount: inv.total,
      ),
    ),
    ...transferReceipts.map(
      (rec) => (
        bankAccountSnapshot: rec.bankAccountSnapshot,
        bankReference: rec.bankReference,
        amount: rec.total,
      ),
    ),
  ], useBankAccounts: useBankAccounts);

  pw.Widget row(
    String label,
    String value, {
    bool bold = false,
    double? fontSize,
  }) {
    final style = pw.TextStyle(
      fontSize: fontSize ?? contentSize,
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

  List<pw.Widget> buildBankLines(
    String title,
    List<BankBreakdownEntry> entries,
  ) {
    if (entries.isEmpty) return const [];
    return [
      pw.SizedBox(height: 2),
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: contentSize - 1,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.grey700,
        ),
      ),
      ...entries.map(
        (entry) => row(
          '  ${entry.bankName} (${entry.count}):',
          NumberFormatter.convertToMoneyLike(entry.totalCents),
          fontSize: contentSize - 1,
        ),
      ),
    ];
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
            'ARQUEO DE OPERACIONES',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: titleSize,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Divider(),
          row('Usuario:', userName),
          pw.SizedBox(height: 2),
          row('Fecha:', dateFormat.format(targetDate)),
          pw.Divider(),
          row(
            'Facturas contado (${cashInvoices.length}):',
            NumberFormatter.convertToMoneyLike(cashInvoicesTotal),
          ),
          pw.SizedBox(height: 2),
          row(
            'Abonos contado (${cashReceipts.length}):',
            NumberFormatter.convertToMoneyLike(cashReceiptsTotal),
          ),
          pw.SizedBox(height: 2),
          if (initialBalanceTotal > 0) ...[
            row(
              'Saldo inicial (${openingMovements.length}):',
              NumberFormatter.convertToMoneyLike(initialBalanceTotal),
            ),
            pw.SizedBox(height: 2),
          ],
          row(
            'Entradas caja (${cashInMovements.length}):',
            NumberFormatter.convertToMoneyLike(cashInTotal),
          ),
          pw.SizedBox(height: 2),
          row(
            'Salidas caja (${cashOutMovements.length}):',
            '-${NumberFormatter.convertToMoneyLike(cashOutTotal)}',
          ),
          if (result.devolutionTotal > 0 || result.devolutionCount > 0) ...[
            pw.SizedBox(height: 2),
            row(
              'Devoluciones (${result.devolutionCount}):',
              '-${NumberFormatter.convertToMoneyLike(result.devolutionTotal)}',
            ),
          ],
          pw.Divider(),
          row(
            'TOTAL DE EFECTIVO:',
            NumberFormatter.convertToMoneyLike(netCash),
            bold: true,
          ),
          if (countedCash != null) ...[
            pw.SizedBox(height: 2),
            ...() {
              final reconciliation = UserCashArqueoPolicy.reconcileCash(
                expectedCash: netCash,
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
            'TOTAL TARJETAS ($cardCount):',
            NumberFormatter.convertToMoneyLike(cardTotal),
          ),
          ...buildBankLines('Tarjetas por banco:', cardByBank),
          pw.SizedBox(height: 2),
          row(
            'TOTAL TRANSFERENCIAS ($transferCount):',
            NumberFormatter.convertToMoneyLike(transferTotal),
          ),
          ...buildBankLines('Transferencias por banco:', transferByBank),
          pw.Divider(),
          row(
            'TOTAL:',
            NumberFormatter.convertToMoneyLike(totalGeneral),
            bold: true,
          ),
          pw.SizedBox(height: 4),
          row(
            'TOTAL DE CRÉDITOS (${creditInvoices.length}):',
            NumberFormatter.convertToMoneyLike(creditTotal),
            bold: true,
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

/// Nombre estándar del ticket de arqueo de operaciones por usuario.
String buildUserOperationsFileName(UserInDb? user, DateTime? date) {
  final rawName = (user?.username.trim().isNotEmpty ?? false)
      ? user!.username.trim()
      : 'todos';
  final safeName = rawName.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
  final formattedDate = DateFormat('yyyyMMdd').format(date ?? DateTime.now());

  return 'arqueo_operaciones_${safeName}_$formattedDate.pdf';
}
