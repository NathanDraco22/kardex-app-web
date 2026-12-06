import 'package:intl/intl.dart';
import 'package:kardex_app_front/src/tools/cache/image_bytes_resolver.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Arqueo de efectivo de un usuario en formato A4.
class UserCashArqueoPdfTemplate implements PdfTemplate {
  UserCashArqueoPdfTemplate({
    required this.result,
    required this.user,
    required this.branch,
    required this.date,
    required this.summary,
    this.countedCash,
  });

  final TotalsResult result;
  final UserInDb user;
  final BranchInDb branch;
  final DateTime date;
  final UserCashArqueoSummary summary;
  final int? countedCash;

  @override
  Future<pw.Document> buildDocument() async {
    await branch.resolveLogoBytes();
    final doc = await PdfTheme.newDocumentWithUnicodeBaseFont();

    final dayFormat = DateFormat('dd/MM/yyyy');
    final timeFormat = DateFormat('hh:mm a');
    final dateStr = dayFormat.format(date);
    final emittedAt = '${dayFormat.format(DateTime.now())} ${timeFormat.format(DateTime.now())}';
    final activeMovements = result.shiftCashMovements.where((movement) => !movement.isDeleted).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 32),
        footer: (context) => _buildFooter(context, dateStr),
        build: (context) => [
          _buildHeader(emittedAt),
          pw.SizedBox(height: 12),
          _buildInfoCard(dateStr),
          pw.SizedBox(height: 14),
          _buildKpiRow(),
          pw.SizedBox(height: 16),
          _sectionTitle('Resumen de Caja Física (Efectivo)'),
          _buildCashSummary(),
          if (activeMovements.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _sectionTitle('Movimientos de Caja (${activeMovements.length})'),
            _buildMovementsTable(activeMovements),
          ],
          pw.SizedBox(height: 28),
          _buildSignatures(),
        ],
      ),
    );

    return doc;
  }

  pw.Widget _buildHeader(String emittedAt) {
    final branchImage = branch.image;

    return pw.Column(
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (branchImage != null && branchImage.isNotEmpty) ...[
                    pw.Image(
                      pw.MemoryImage(branchImage),
                      width: 48,
                      height: 48,
                      fit: pw.BoxFit.contain,
                    ),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          branch.name,
                          style: const pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        if (branch.formattedRuc != null)
                          pw.Text(
                            branch.formattedRuc!,
                            style: const pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey700,
                            ),
                          ),
                        if (branch.address.isNotEmpty) ...[
                          pw.SizedBox(height: 2),
                          pw.Text(
                            branch.address,
                            style: const pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey700,
                            ),
                          ),
                        ],
                        if (branch.phone.isNotEmpty || branch.email.isNotEmpty)
                          pw.Text(
                            [
                              if (branch.phone.isNotEmpty) 'Tel: ${branch.phone}',
                              if (branch.email.isNotEmpty) branch.email,
                            ].join('  |  '),
                            style: const pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 16),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    border: pw.Border.all(color: PdfColors.black, width: 1.2),
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.Text(
                    'ARQUEO DE USUARIO',
                    style: const pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  'Emisión: $emittedAt',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Container(height: 1.5, color: PdfColors.black),
      ],
    );
  }

  pw.Widget _buildInfoCard(String dateStr) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Usuario: ${user.username}',
                style: const pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Rol: ${user.role}',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Fecha de operaciones: $dateStr',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Dinero en efectivo: '
                '${NumberFormatter.convertToMoneyLike(summary.netCash)}',
                style: const pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildKpiRow() {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _kpiCard(
            'DINERO EN EFECTIVO',
            summary.netCash,
            summary.netCash < 0 ? PdfColors.red800 : PdfColors.green800,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _kpiCard(
            'ENTRADAS',
            summary.regularCashInMovementsTotal,
            PdfColors.green800,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _kpiCard(
            'SALIDAS',
            summary.cashOutMovementsTotal,
            PdfColors.red800,
          ),
        ),
      ],
    );
  }

  pw.Widget _kpiCard(String label, int amount, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey50,
        border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            NumberFormatter.convertToMoneyLike(amount),
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.only(bottom: 4),
      margin: const pw.EdgeInsets.only(bottom: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.black, width: 1),
        ),
      ),
      child: pw.Text(
        title.toUpperCase(),
        style: const pw.TextStyle(
          fontSize: 9.5,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _buildCashSummary() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        children: [
          _summaryRow(
            'Facturas de contado',
            count: summary.cashInvoicesCount,
            amount: summary.cashInvoicesTotal,
          ),
          _summaryRow(
            'Abonos de contado',
            count: summary.cashReceiptsCount,
            amount: summary.cashReceiptsTotal,
          ),
          if (summary.initialBalanceTotal > 0)
            _summaryRow(
              'Saldo inicial',
              count: summary.initialBalanceCount,
              amount: summary.initialBalanceTotal,
            ),
          _summaryRow(
            'Entradas de caja',
            count: summary.cashInMovementsCount - summary.initialBalanceCount,
            amount: summary.regularCashInMovementsTotal,
          ),
          _summaryRow(
            'Devoluciones confirmadas',
            count: summary.devolutionCount,
            amount: summary.devolutionTotal,
            negative: true,
          ),
          _summaryRow(
            'Salidas de caja',
            count: summary.cashOutMovementsCount,
            amount: summary.cashOutMovementsTotal,
            negative: true,
            showDivider: false,
          ),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.black, width: 1),
                bottom: pw.BorderSide(color: PdfColors.black, width: 1),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'TOTAL DE EFECTIVO',
                  style: const pw.TextStyle(
                    fontSize: 10.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  NumberFormatter.convertToMoneyLike(summary.netCash),
                  style: const pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (countedCash != null) ...[
            pw.SizedBox(height: 6),
            ...() {
              final reconciliation = UserCashArqueoPolicy.reconcileCash(
                expectedCash: summary.netCash,
                countedCash: countedCash!,
              );
              final (statusLabel, statusColor) = switch (reconciliation.status) {
                CashReconciliationStatus.exact => (
                  'Cuadre exacto',
                  PdfColors.green800,
                ),
                CashReconciliationStatus.surplus => (
                  '+${NumberFormatter.convertToMoneyLike(reconciliation.difference)}',
                  PdfColors.indigo800,
                ),
                CashReconciliationStatus.shortage => (
                  '-${NumberFormatter.convertToMoneyLike(reconciliation.difference.abs())}',
                  PdfColors.red800,
                ),
              };
              return [
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey50,
                    border: pw.Border.all(color: statusColor, width: 0.8),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(4),
                    ),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Efectivo contado: ${NumberFormatter.convertToMoneyLike(reconciliation.countedCash)}',
                        style: const pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        statusLabel,
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ];
            }(),
          ],
          _summaryRow(
            'TOTAL TARJETAS',
            count: summary.cardInvoicesCount,
            amount: summary.cardInvoicesTotal,
          ),
          _summaryRow(
            'TOTAL TRANSFERENCIAS',
            count: summary.transferInvoicesCount,
            amount: summary.transferInvoicesTotal,
            showDivider: false,
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: PdfColors.black, width: 1),
                bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'TOTAL',
                  style: const pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  NumberFormatter.convertToMoneyLike(summary.totalGeneral),
                  style: const pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          _summaryRow(
            'TOTAL DE CRÉDITOS',
            count: summary.creditInvoicesCount,
            amount: summary.creditInvoicesTotal,
            informative: true,
          ),
          _summaryRow(
            'Notas de crédito',
            count: summary.creditNoteCount,
            amount: summary.creditNoteTotal,
            informative: true,
            showDivider: false,
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Text(
              UserCashArqueoPolicy.informativePaymentsNote,
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColors.grey700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _summaryRow(
    String label, {
    required int count,
    required int amount,
    bool negative = false,
    bool informative = false,
    bool showDivider = true,
  }) {
    final labelColor = informative ? PdfColors.grey600 : PdfColors.black;
    final amountColor = informative ? PdfColors.grey600 : (negative ? PdfColors.red800 : PdfColors.black);

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      decoration: showDivider
          ? const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
              ),
            )
          : null,
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 9, color: labelColor),
            ),
          ),
          pw.Text(
            '($count)',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
          pw.SizedBox(width: 10),
          pw.Text(
            '${negative ? '-' : ''}'
            '${NumberFormatter.convertToMoneyLike(amount)}',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildMovementsTable(List<ShiftCashMovementInDb> movements) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FixedColumnWidth(50),
        1: const pw.FixedColumnWidth(62),
        2: const pw.FlexColumnWidth(),
        3: const pw.FixedColumnWidth(82),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          children: [
            _tableCell('Hora', bold: true),
            _tableCell('Tipo', bold: true),
            _tableCell('Motivo', bold: true),
            _tableCell('Monto', bold: true, alignRight: true),
          ],
        ),
        ...movements.map((movement) {
          final isIn = movement.type == CashMovementType.inMovement;
          return pw.TableRow(
            children: [
              _tableCell(DateTimeTool.formatHHmm(movement.createdAt)),
              _tableCell(movement.type.display),
              _tableCell(
                movement.reason.isNotEmpty ? movement.reason : 'Sin motivo',
              ),
              _tableCell(
                '${isIn ? '+' : '-'}'
                '${NumberFormatter.convertToMoneyLike(movement.amount)}',
                bold: true,
                alignRight: true,
              ),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _tableCell(
    String text, {
    bool bold = false,
    bool alignRight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  pw.Widget _buildSignatures() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
      children: [
        _signatureColumn('Cajero / Responsable', user.username),
        pw.SizedBox(width: 40),
        _signatureColumn('Supervisor / Recibido por', ''),
      ],
    );
  }

  pw.Widget _signatureColumn(String role, String name) {
    return pw.Expanded(
      child: pw.Column(
        children: [
          pw.Container(height: 1, color: PdfColors.black),
          pw.SizedBox(height: 4),
          pw.Text(
            role,
            style: const pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (name.isNotEmpty)
            pw.Text(
              name,
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColors.grey700,
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context, String dateStr) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.6),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(
              '${branch.name}  •  ${user.username}  •  $dateStr',
              style: const pw.TextStyle(
                fontSize: 7.5,
                color: PdfColors.grey600,
              ),
            ),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(
              fontSize: 7.5,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }
}
