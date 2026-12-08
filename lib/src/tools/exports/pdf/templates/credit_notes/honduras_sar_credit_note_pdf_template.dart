import 'package:kardex_app_front/src/tools/cache/image_bytes_resolver.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class HondurasSarCreditNotePdfTemplate implements PdfTemplate {
  final CreditNoteInDb creditNote;
  final BranchInDb branch;
  final FiscalPolicy? fiscalPolicy;

  HondurasSarCreditNotePdfTemplate({
    required this.creditNote,
    required this.branch,
    this.fiscalPolicy,
  });

  @override
  Future<pw.Document> buildDocument() async {
    await branch.resolveLogoBytes();
    final doc = await PdfTheme.newDocument();

    final fiscalData = creditNote.fiscalData;
    final hnProps = HondurasSarProps.fromMap(fiscalData?.props ?? const {});
    final emisor = HondurasEmisorProps.fromMap(
      fiscalPolicy?.settings.props ?? const {},
    );
    final breakdown = fiscalData?.taxBreakdown ?? const FiscalTaxBreakdown();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return [
            if (creditNote.status == CreditNoteStatus.cancelled)
              _buildCancelledBanner(),
            _buildHeader(fiscalData, hnProps, emisor),
            pw.SizedBox(height: 10),
            _buildModifiedDocumentSection(hnProps),
            pw.SizedBox(height: 8),
            _buildBuyerSection(hnProps),
            pw.SizedBox(height: 10),
            _buildTableSection(hnProps),
            pw.Divider(color: PdfColors.grey400),
            _buildTotalsSection(breakdown),
            pw.SizedBox(height: 12),
            _buildSignatureSection(),
            pw.SizedBox(height: 10),
            _buildFooterSection(),
          ];
        },
      ),
    );

    return doc;
  }

  pw.Widget _buildCancelledBanner() {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      decoration: pw.BoxDecoration(
        color: PdfColors.red50,
        border: pw.Border.all(color: PdfColors.red700, width: 2),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Center(
        child: pw.Text(
          'ANULADA',
          style: const pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 18,
            color: PdfColors.red800,
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }

  pw.Widget _buildHeader(
    InvoiceFiscalData? fiscalData,
    HondurasSarProps hnProps,
    HondurasEmisorProps emisor,
  ) {
    final branchImage = branch.image;
    final legalName =
        emisor.legalName.trim().isNotEmpty ? emisor.legalName.trim() : branch.name;
    final commercialName = emisor.commercialName.trim();
    final rtn = emisor.rtn.trim();
    final hqAddress = emisor.headquartersAddress.trim();
    final phone = emisor.phone.trim().isNotEmpty ? emisor.phone.trim() : branch.phone;
    final email = emisor.email.trim().isNotEmpty ? emisor.email.trim() : branch.email;
    final fiscalNumber = (fiscalData?.fiscalNumber ?? '').trim().isNotEmpty
        ? fiscalData!.fiscalNumber.trim()
        : creditNote.docNumber;
    final currencyCode = (fiscalData?.currencyCode ?? '').trim().isNotEmpty
        ? fiscalData!.currencyCode!.trim()
        : 'HNL';
    final exchangeRate = fiscalData?.exchangeRateAtIssue;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 6,
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (branchImage != null && branchImage.isNotEmpty) ...[
                    pw.Image(
                      pw.MemoryImage(branchImage),
                      width: 56,
                      height: 56,
                    ),
                    pw.SizedBox(width: 10),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          legalName,
                          style: const pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        if (commercialName.isNotEmpty && commercialName != legalName)
                          pw.Text(
                            'Nombre Comercial: $commercialName',
                            style: const pw.TextStyle(
                              fontSize: 9.5,
                              color: PdfColors.grey800,
                            ),
                          ),
                        if (rtn.isNotEmpty)
                          pw.Text(
                            'RTN: $rtn',
                            style: const pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 9.5,
                              color: PdfColors.grey800,
                            ),
                          )
                        else if (branch.formattedRuc != null)
                          pw.Text(
                            branch.formattedRuc!,
                            style: const pw.TextStyle(
                              fontSize: 9.5,
                              color: PdfColors.grey700,
                            ),
                          ),
                        if (hqAddress.isNotEmpty)
                          pw.Text(
                            'Casa Matriz: $hqAddress',
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey700,
                            ),
                          ),
                        if (branch.address.trim().isNotEmpty)
                          pw.Text(
                            'Establecimiento: ${branch.address.trim()}',
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey700,
                            ),
                          ),
                        if (phone.isNotEmpty || email.isNotEmpty)
                          pw.Text(
                            [
                              if (phone.isNotEmpty) 'Tel: $phone',
                              if (email.isNotEmpty) 'Correo: $email',
                            ].join(' | '),
                            style: const pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(
              flex: 5,
              child: pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'NOTA DE CRÉDITO',
                      style: const pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 14,
                        color: PdfColors.indigo900,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'No. $fiscalNumber',
                      style: const pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10.5,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Fecha Emisión: ${DateTimeTool.formatddMMyy(creditNote.createdAt)} ${DateTimeTool.formatHHmm(creditNote.createdAt)}',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey800,
                      ),
                    ),
                    pw.Text(
                      exchangeRate != null
                          ? 'Moneda: $currencyCode | T.C.: ${exchangeRate.toStringAsFixed(4)}'
                          : 'Moneda: $currencyCode',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'CAI: ${hnProps.cai.isNotEmpty ? hnProps.cai : '-'}',
                style: const pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 9,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      'Rango Autorizado: ${_orDash(hnProps.authorizedRangeStart)} al ${_orDash(hnProps.authorizedRangeEnd)}',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Text(
                    'Fecha Límite de Emisión: ${hnProps.emissionDeadline.isNotEmpty ? hnProps.emissionDeadline : '-'}',
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildModifiedDocumentSection(HondurasSarProps hnProps) {
    final sourceNumber =
        (hnProps.sourceInvoiceFiscalNumber ?? '').trim().isNotEmpty
            ? hnProps.sourceInvoiceFiscalNumber!.trim()
            : creditNote.originalInvoiceDocNumber.trim();
    final sourceCai = (hnProps.sourceInvoiceCai ?? '').trim();
    final sourceDate = hnProps.sourceInvoiceDate != null
        ? DateTimeTool.formatddMMyy(
            DateTime.fromMillisecondsSinceEpoch(hnProps.sourceInvoiceDate!),
          )
        : '-';
    final reason = (hnProps.creditNoteReason ?? '').trim().isNotEmpty
        ? hnProps.creditNoteReason!.trim()
        : creditNote.description.trim();

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: pw.BoxDecoration(
        color: PdfColors.indigo50,
        border: pw.Border.all(color: PdfColors.indigo200),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'COMPROBANTE MODIFICADO',
            style: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8.5,
              color: PdfColors.indigo900,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  'N.º Factura Origen: ${_orDash(sourceNumber)}',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9,
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                'Fecha Factura Origen: $sourceDate',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'CAI Factura Origen: ${_orDash(sourceCai)}',
            style: const pw.TextStyle(fontSize: 8.5),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Motivo: ${_orDash(reason)}',
            style: const pw.TextStyle(fontSize: 8.5),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildBuyerSection(HondurasSarProps hnProps) {
    final buyerName = creditNote.clientInfo.name.trim().isNotEmpty
        ? creditNote.clientInfo.name.trim()
        : 'CONSUMIDOR FINAL';
    final rawId = hnProps.buyerIdNumber.trim().isNotEmpty
        ? hnProps.buyerIdNumber.trim()
        : (creditNote.clientInfo.cardId?.trim() ?? '');
    final buyerIdDisplay = rawId.isNotEmpty ? rawId : 'CONSUMIDOR FINAL';
    final idLabel = hnProps.buyerIdType != HondurasBuyerIdType.none
        ? '${hnProps.buyerIdType.apiValue}: '
        : 'RTN / Identificación: ';

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey50,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 6,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'DATOS DEL ADQUIRENTE',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 8.5,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Nombre / Razón Social: $buyerName',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  '$idLabel$buyerIdDisplay',
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
                if (creditNote.clientInfo.address != null &&
                    creditNote.clientInfo.address!.trim().isNotEmpty) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Dirección: ${creditNote.clientInfo.address!.trim()}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            flex: 4,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'INFORMACIÓN ADICIONAL',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 8.5,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'Modalidad: ${creditNote.type.display}',
                  style: const pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.right,
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Emitido por: ${creditNote.createdBy.name}',
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.right,
                ),
                if (creditNote.appliedReceiptDocNumber != null &&
                    creditNote.appliedReceiptDocNumber!.trim().isNotEmpty)
                  pw.Text(
                    'Aplicada en Recibo: #${creditNote.appliedReceiptDocNumber!.trim()}',
                    style: const pw.TextStyle(fontSize: 8.5),
                    textAlign: pw.TextAlign.right,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTableSection(HondurasSarProps hnProps) {
    final isExoneratedBuyer = hnProps.buyerType == HondurasBuyerType.exonerated;
    final hasItems = creditNote.type == CreditNoteType.devolution &&
        creditNote.returnedItems.isNotEmpty;

    return pw.Column(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 1,
                child: pw.Text(
                  'Cant.',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 4,
                child: pw.Text(
                  'Descripción',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'P. Unit.',
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'Desc.',
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  'Total',
                  textAlign: pw.TextAlign.right,
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
              ),
              pw.SizedBox(
                width: 28,
                child: pw.Text(
                  'Imp.',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasItems)
          ...List.generate(creditNote.returnedItems.length, (index) {
            final item = creditNote.returnedItems[index];
            final isOdd = index % 2 != 0;
            final taxMark = _taxMarkForItem(item, isExoneratedBuyer);

            return pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              color: isOdd ? PdfColors.white : PdfColors.grey50,
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      item.formattedDisplayQuantity,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  ),
                  pw.Expanded(
                    flex: 4,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          item.product.name,
                          style: const pw.TextStyle(fontSize: 9.5),
                        ),
                        if (item.displayUnitName.isNotEmpty)
                          pw.Text(
                            item.displayUnitName,
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.grey600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      NumberFormatter.convertToMoneyLike(item.displayUnitPrice),
                      textAlign: pw.TextAlign.right,
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      NumberFormatter.convertToMoneyLike(item.totalDiscount),
                      textAlign: pw.TextAlign.right,
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      NumberFormatter.convertToMoneyLike(item.total),
                      textAlign: pw.TextAlign.right,
                      style: const pw.TextStyle(fontSize: 9.5),
                    ),
                  ),
                  pw.SizedBox(
                    width: 28,
                    child: pw.Text(
                      taxMark,
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            );
          })
        else
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            color: PdfColors.grey50,
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    '1',
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                ),
                pw.Expanded(
                  flex: 4,
                  child: pw.Text(
                    creditNote.description.trim().isNotEmpty
                        ? creditNote.description.trim()
                        : 'Ajuste por Nota de Crédito',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(creditNote.amount),
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(0),
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(creditNote.amount),
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                ),
                pw.SizedBox(width: 28),
              ],
            ),
          ),
      ],
    );
  }

  String _taxMarkForItem(SaleItem item, bool isExoneratedBuyer) {
    final category = isExoneratedBuyer && item.taxCategory == TaxCategory.taxed
        ? TaxCategory.exonerated
        : item.taxCategory;

    switch (category) {
      case TaxCategory.taxed:
        return 'G';
      case TaxCategory.exempt:
        return 'E';
      case TaxCategory.exonerated:
        return 'EX';
      case TaxCategory.zeroRate:
        return 'T0';
      case TaxCategory.nonSubject:
        return 'E';
    }
  }

  pw.Widget _buildTotalsSection(FiscalTaxBreakdown breakdown) {
    final line15 = _findTaxLine(breakdown, 15.0);
    final line18 = _findTaxLine(breakdown, 18.0);
    final otherLines = breakdown.taxLines
        .where(
          (line) =>
              (line.rate - 15.0).abs() >= 0.01 &&
              (line.rate - 18.0).abs() >= 0.01,
        )
        .toList();

    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          _buildTotalRow(
            'Importe Exonerado:',
            NumberFormatter.convertToMoneyLike(breakdown.exoneratedAmount),
          ),
          _buildTotalRow(
            'Importe Exento:',
            NumberFormatter.convertToMoneyLike(breakdown.exemptAmount),
          ),
          if (breakdown.zeroRateAmount > 0)
            _buildTotalRow(
              'Importe Tasa Cero:',
              NumberFormatter.convertToMoneyLike(breakdown.zeroRateAmount),
            ),
          _buildTotalRow(
            'Importe Gravado 15%:',
            NumberFormatter.convertToMoneyLike(line15?.baseAmount ?? 0),
          ),
          _buildTotalRow(
            'Importe Gravado 18%:',
            NumberFormatter.convertToMoneyLike(line18?.baseAmount ?? 0),
          ),
          for (final extra in otherLines)
            _buildTotalRow(
              'Importe Gravado ${_formatRate(extra.rate)}%:',
              NumberFormatter.convertToMoneyLike(extra.baseAmount),
            ),
          _buildTotalRow(
            'ISV 15%:',
            NumberFormatter.convertToMoneyLike(line15?.taxAmount ?? 0),
          ),
          _buildTotalRow(
            'ISV 18%:',
            NumberFormatter.convertToMoneyLike(line18?.taxAmount ?? 0),
          ),
          for (final extra in otherLines)
            _buildTotalRow(
              'ISV ${_formatRate(extra.rate)}%:',
              NumberFormatter.convertToMoneyLike(extra.taxAmount),
            ),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 8),
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            child: pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  'Total Nota de Crédito:',
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(creditNote.amount),
                    style: const pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSignatureSection() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'ACUSE DE RECIBO DEL ADQUIRENTE',
            style: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8.5,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(
                      height: 1,
                      color: PdfColors.grey600,
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Recibido por',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(
                      height: 1,
                      color: PdfColors.grey600,
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'N.º Identidad',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(
                      height: 1,
                      color: PdfColors.grey600,
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Firma',
                      style: const pw.TextStyle(fontSize: 8.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooterSection() {
    final amountInWords = AmountToWordsEsHn.format(creditNote.amount);
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            'SON: $amountInWords',
            style: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9.5,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Original: Cliente / Copia: Obligado Tributario Emisor',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'La factura es beneficio de todos, ¡exíjala!',
            style: const pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  FiscalTaxLine? _findTaxLine(FiscalTaxBreakdown breakdown, double targetRate) {
    for (final line in breakdown.taxLines) {
      if ((line.rate - targetRate).abs() < 0.01) {
        return line;
      }
    }
    return null;
  }

  String _formatRate(double rate) {
    if (rate == rate.roundToDouble()) {
      return rate.toInt().toString();
    }
    return rate.toString();
  }

  String _orDash(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '-' : trimmed;
  }

  pw.Widget _buildTotalRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.end,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              fontSize: 9.5,
              color: PdfColors.black,
            ),
          ),
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              value,
              style: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9.5,
              ),
              textAlign: pw.TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
