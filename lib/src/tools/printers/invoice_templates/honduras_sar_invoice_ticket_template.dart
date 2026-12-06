import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:kardex_app_front/src/tools/cache/image_bytes_resolver.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> generateHondurasSarInvoiceTicketPdf(
  InvoiceInDb invoice,
  BranchInDb branch, {
  PaperSize paperSize = PaperSize.mm80,
  double? extraRightMarginMm,
  InvoiceDisplayConfig? displayConfig,
  FiscalPolicy? fiscalPolicy,
}) async {
  final effectiveDisplayConfig = displayConfig ?? BaseInvoice.displayConfig;
  final pdf = pw.Document();
  final currencyFormat = NumberFormatter.currencyFormat;

  final pageFormat = await PrintManager.getTicketPageFormat(
    paperSize,
    extraRightMarginMm: extraRightMarginMm,
  );
  final branchImage = await branch.resolveLogoBytes();

  final fiscalData = invoice.fiscalData;
  final hnProps = HondurasSarProps.fromMap(fiscalData?.props ?? const {});
  final emisor = HondurasEmisorProps.fromMap(
    fiscalPolicy?.settings.props ?? const {},
  );
  final breakdown = fiscalData?.taxBreakdown ?? const FiscalTaxBreakdown();

  final legalName =
      emisor.legalName.trim().isNotEmpty ? emisor.legalName.trim() : branch.name;
  final commercialName = emisor.commercialName.trim();
  final rtn = emisor.rtn.trim();
  final hqAddress = emisor.headquartersAddress.trim();
  final phone = emisor.phone.trim().isNotEmpty ? emisor.phone.trim() : branch.phone;
  final email = emisor.email.trim().isNotEmpty ? emisor.email.trim() : branch.email;
  final fiscalNumber = (fiscalData?.fiscalNumber ?? '').trim().isNotEmpty
      ? fiscalData!.fiscalNumber.trim()
      : invoice.docNumber;
  final currencyCode = (fiscalData?.currencyCode ?? '').trim().isNotEmpty
      ? fiscalData!.currencyCode!.trim()
      : 'HNL';
  final exchangeRate = fiscalData?.exchangeRateAtIssue;

  final buyerName = invoice.clientInfo.name.trim().isNotEmpty
      ? invoice.clientInfo.name.trim()
      : 'CONSUMIDOR FINAL';
  final rawBuyerId = hnProps.buyerIdNumber.trim().isNotEmpty
      ? hnProps.buyerIdNumber.trim()
      : (invoice.clientInfo.cardId?.trim() ?? '');
  final buyerIdDisplay =
      rawBuyerId.isNotEmpty ? rawBuyerId : 'CONSUMIDOR FINAL';
  final buyerIdPrefix = hnProps.buyerIdType != HondurasBuyerIdType.none
      ? '${hnProps.buyerIdType.apiValue}: '
      : 'RTN/ID: ';

  String paymentType = invoice.paymentType.typeLabel;
  if ((invoice.paymentType == PaymentType.card ||
          invoice.paymentType == PaymentType.transfer) &&
      invoice.bankReference.trim().isNotEmpty) {
    paymentType = '$paymentType - Ref: ${invoice.bankReference.trim()}';
  }

  final hasExoneration = hnProps.buyerType == HondurasBuyerType.exonerated ||
      hnProps.exemptPurchaseOrderNumber.trim().isNotEmpty ||
      hnProps.exoneratedRegistryNumber.trim().isNotEmpty ||
      hnProps.sagRegistryNumber.trim().isNotEmpty;
  final isExoneratedBuyer = hnProps.buyerType == HondurasBuyerType.exonerated;

  final line15 = _findTaxLine(breakdown, 15.0);
  final line18 = _findTaxLine(breakdown, 18.0);
  final otherLines = breakdown.taxLines
      .where(
        (line) =>
            (line.rate - 15.0).abs() >= 0.01 &&
            (line.rate - 18.0).abs() >= 0.01,
      )
      .toList();

  final imageSize = TicketSettings.logoSize(paperSize);
  final fontSize = TicketSettings.contentFontSize(paperSize);
  final smallFontSize = (fontSize - 1).clamp(6.5, 12.0).toDouble();
  final descriptionFlex = paperSize == PaperSize.mm80 ? 4 : 3;

  pdf.addPage(
    pw.Page(
      theme: pw.ThemeData(
        defaultTextStyle: pw.TextStyle(
          font: await TicketSettings.ticketFont(paperSize),
          fontBold: await TicketSettings.ticketFontBold(paperSize),
          fontFallback: [await TicketSettings.ticketFallbackFont()],
        ),
      ),
      pageFormat: pageFormat,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            if (invoice.isCancelled)
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 4),
                padding: const pw.EdgeInsets.symmetric(vertical: 3),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.red800, width: 1.5),
                ),
                child: pw.Text(
                  '*** ANULADA ***',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: fontSize + 2,
                    color: PdfColors.red800,
                  ),
                ),
              ),
            if (branchImage != null && branchImage.isNotEmpty)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Image(
                    pw.MemoryImage(branchImage),
                    width: imageSize,
                    height: imageSize,
                  ),
                ],
              ),
            pw.Text(
              legalName,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: fontSize + 2,
              ),
              textAlign: pw.TextAlign.center,
            ),
            if (commercialName.isNotEmpty && commercialName != legalName)
              pw.Text(
                commercialName,
                style: pw.TextStyle(fontSize: fontSize),
                textAlign: pw.TextAlign.center,
              ),
            if (rtn.isNotEmpty)
              pw.Text(
                'RTN: $rtn',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: fontSize,
                ),
                textAlign: pw.TextAlign.center,
              )
            else if (branch.formattedRuc != null)
              pw.Text(
                branch.formattedRuc!,
                style: pw.TextStyle(fontSize: fontSize),
                textAlign: pw.TextAlign.center,
              ),
            if (hqAddress.isNotEmpty)
              pw.Text(
                'Matriz: $hqAddress',
                style: pw.TextStyle(fontSize: smallFontSize),
                textAlign: pw.TextAlign.center,
              ),
            if (branch.address.trim().isNotEmpty)
              pw.Text(
                'Sucursal: ${branch.address.trim()}',
                style: pw.TextStyle(fontSize: smallFontSize),
                textAlign: pw.TextAlign.center,
              ),
            if (phone.isNotEmpty)
              pw.Text(
                'Tel: $phone',
                style: pw.TextStyle(fontSize: smallFontSize),
                textAlign: pw.TextAlign.center,
              ),
            if (email.isNotEmpty)
              pw.Text(
                email,
                style: pw.TextStyle(fontSize: smallFontSize),
                textAlign: pw.TextAlign.center,
              ),
            pw.SizedBox(height: 3),
            pw.Text(
              'FACTURA',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: fontSize + 1,
              ),
              textAlign: pw.TextAlign.center,
            ),
            pw.Text(
              'No. $fiscalNumber',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: fontSize,
              ),
              textAlign: pw.TextAlign.center,
            ),
            pw.Divider(color: PdfColors.grey),
            pw.Text(
              'CAI: ${hnProps.cai.isNotEmpty ? hnProps.cai : '-'}',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: smallFontSize,
              ),
            ),
            pw.Text(
              'Rango: ${hnProps.authorizedRangeStart} al ${hnProps.authorizedRangeEnd}',
              style: pw.TextStyle(fontSize: smallFontSize),
            ),
            pw.Text(
              'Fecha Límite Emisión: ${hnProps.emissionDeadline.isNotEmpty ? hnProps.emissionDeadline : '-'}',
              style: pw.TextStyle(fontSize: smallFontSize),
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  DateFormat('dd/MM/yyyy').format(invoice.createdAt),
                  style: pw.TextStyle(fontSize: smallFontSize),
                ),
                pw.Text(
                  DateFormat('hh:mm a').format(invoice.createdAt),
                  style: pw.TextStyle(fontSize: smallFontSize),
                ),
              ],
            ),
            pw.Text(
              exchangeRate != null
                  ? 'Moneda: $currencyCode | T.C.: ${exchangeRate.toStringAsFixed(4)}'
                  : 'Moneda: $currencyCode',
              style: pw.TextStyle(fontSize: smallFontSize),
            ),
            pw.Divider(color: PdfColors.grey),
            pw.Text(
              'Cliente: $buyerName',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: fontSize,
              ),
            ),
            pw.Text(
              '$buyerIdPrefix$buyerIdDisplay',
              style: pw.TextStyle(fontSize: fontSize),
            ),
            pw.Text(
              'Pago: $paymentType',
              style: pw.TextStyle(fontSize: smallFontSize),
            ),
            pw.Text(
              'Vendedor: ${invoice.createdBy.name}',
              style: pw.TextStyle(fontSize: smallFontSize),
            ),
            if (invoice.orderInfo != null)
              pw.Text(
                'Pedido: ${invoice.orderInfo!.docNumber}',
                style: pw.TextStyle(fontSize: smallFontSize),
              ),
            if (effectiveDisplayConfig.showOrderCreator &&
                invoice.invoicedBy != null &&
                invoice.invoicedBy!.name.trim().isNotEmpty)
              pw.Text(
                'Facturado por: ${invoice.invoicedBy!.name}',
                style: pw.TextStyle(fontSize: smallFontSize),
              ),
            if (invoice.description.trim().isNotEmpty)
              pw.Text(
                'Obs: ${invoice.description.trim()}',
                style: pw.TextStyle(
                  fontSize: smallFontSize,
                  fontStyle: pw.FontStyle.italic,
                ),
              ),
            if (hasExoneration) ...[
              pw.Divider(color: PdfColors.grey),
              pw.Text(
                'EXONERACIÓN',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: smallFontSize,
                ),
              ),
              pw.Text(
                'Orden Exenta: ${_orDash(hnProps.exemptPurchaseOrderNumber)}',
                style: pw.TextStyle(fontSize: smallFontSize),
              ),
              pw.Text(
                'Constancia Exon.: ${_orDash(hnProps.exoneratedRegistryNumber)}',
                style: pw.TextStyle(fontSize: smallFontSize),
              ),
              pw.Text(
                'Reg. SAG: ${_orDash(hnProps.sagRegistryNumber)}',
                style: pw.TextStyle(fontSize: smallFontSize),
              ),
            ],
            pw.Divider(color: PdfColors.grey),
            pw.Row(
              children: [
                pw.Expanded(
                  flex: descriptionFlex,
                  child: pw.Text(
                    'Descripción',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: smallFontSize,
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'Cant',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: smallFontSize,
                    ),
                  ),
                ),
                if (paperSize == PaperSize.mm80)
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'P/U',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: smallFontSize,
                      ),
                    ),
                  ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'Total',
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: smallFontSize,
                    ),
                  ),
                ),
              ],
            ),
            pw.Divider(color: PdfColors.grey800),
            ...invoice.saleItems.map((item) {
              final mark = _taxMarkForItem(item, isExoneratedBuyer);
              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: descriptionFlex,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '[$mark] ${item.product.name}',
                            maxLines: 3,
                            overflow: pw.TextOverflow.clip,
                            style: pw.TextStyle(fontSize: smallFontSize),
                          ),
                          pw.Text(
                            item.displayUnitName,
                            style: pw.TextStyle(fontSize: smallFontSize),
                          ),
                          if (paperSize == PaperSize.mm58)
                            pw.Text(
                              'P/U: ${currencyFormat.format(item.displayUnitPrice / 100)}',
                              style: pw.TextStyle(fontSize: smallFontSize),
                            ),
                          if (item.totalDiscount > 0)
                            pw.Text(
                              'Desc: ${currencyFormat.format(item.totalDiscount / 100)}',
                              style: pw.TextStyle(fontSize: smallFontSize),
                            ),
                          ...item
                              .trackingDetailLines(
                                uniqueIdLabel:
                                    effectiveDisplayConfig.saleUniqueIdLabel,
                                showExpirationAndBatch:
                                    effectiveDisplayConfig.showExpirationAndBatch,
                                showUniqueId: effectiveDisplayConfig.showUniqueId,
                              )
                              .map(
                                (line) => pw.Text(
                                  line,
                                  style: pw.TextStyle(
                                    fontSize: smallFontSize,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      flex: 1,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          pw.Text(
                            item.formattedDisplayQuantity,
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(fontSize: smallFontSize),
                          ),
                          if (item.bonQuantity > 0)
                            pw.Text(
                              '+${item.formattedDisplayBonQuantity}b',
                              textAlign: pw.TextAlign.center,
                              style: pw.TextStyle(fontSize: smallFontSize),
                            ),
                        ],
                      ),
                    ),
                    if (paperSize == PaperSize.mm80)
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(
                          NumberFormatter.convertFromCentsToDouble(
                            item.displayUnitPrice,
                          ).toStringAsFixed(2),
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(fontSize: smallFontSize),
                        ),
                      ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        NumberFormatter.convertFromCentsToDouble(
                          item.total,
                        ).toStringAsFixed(2),
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(fontSize: smallFontSize),
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.Divider(color: PdfColors.grey800),
            if (effectiveDisplayConfig.showItemsSummary) ...[
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Ítems: ${invoice.totalItemsCount}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: smallFontSize,
                    ),
                  ),
                  pw.Text(
                    'Cant: ${invoice.formattedTotalItemsQuantity}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: smallFontSize,
                    ),
                  ),
                ],
              ),
              pw.Divider(color: PdfColors.grey),
            ],
            _buildTicketTotalRow(
              'Descuentos y Rebajas:',
              currencyFormat.format(invoice.totalDiscount / 100),
              smallFontSize,
            ),
            _buildTicketTotalRow(
              'Importe Exonerado:',
              currencyFormat.format(breakdown.exoneratedAmount / 100),
              smallFontSize,
            ),
            _buildTicketTotalRow(
              'Importe Exento:',
              currencyFormat.format(breakdown.exemptAmount / 100),
              smallFontSize,
            ),
            if (breakdown.zeroRateAmount > 0)
              _buildTicketTotalRow(
                'Importe Tasa Cero:',
                currencyFormat.format(breakdown.zeroRateAmount / 100),
                smallFontSize,
              ),
            _buildTicketTotalRow(
              'Imp. Gravado 15%:',
              currencyFormat.format((line15?.baseAmount ?? 0) / 100),
              smallFontSize,
            ),
            _buildTicketTotalRow(
              'Imp. Gravado 18%:',
              currencyFormat.format((line18?.baseAmount ?? 0) / 100),
              smallFontSize,
            ),
            for (final extra in otherLines)
              _buildTicketTotalRow(
                'Imp. Grav. ${_formatRate(extra.rate)}%:',
                currencyFormat.format(extra.baseAmount / 100),
                smallFontSize,
              ),
            _buildTicketTotalRow(
              'ISV 15%:',
              currencyFormat.format((line15?.taxAmount ?? 0) / 100),
              smallFontSize,
            ),
            _buildTicketTotalRow(
              'ISV 18%:',
              currencyFormat.format((line18?.taxAmount ?? 0) / 100),
              smallFontSize,
            ),
            for (final extra in otherLines)
              _buildTicketTotalRow(
                'ISV ${_formatRate(extra.rate)}%:',
                currencyFormat.format(extra.taxAmount / 100),
                smallFontSize,
              ),
            pw.Divider(color: PdfColors.grey),
            _buildTicketTotalRow(
              'TOTAL A PAGAR:',
              currencyFormat.format(invoice.total / 100),
              fontSize,
              bold: true,
            ),
            if (invoice.paymentDetail != null) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                'Pagó con: ${invoice.paymentDetail!.formatTenderedLabel(NumberFormatter.currency)}',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(fontSize: smallFontSize),
              ),
              if (invoice.paymentDetail!.changeAmount > 0)
                pw.Text(
                  'Cambio: ${invoice.paymentDetail!.formatChangeLabel(NumberFormatter.currency)}',
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(fontSize: smallFontSize),
                ),
            ],
            pw.Divider(color: PdfColors.grey),
            pw.Text(
              'SON: ${AmountToWordsEsHn.format(invoice.total)}',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: smallFontSize,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Original: Cliente / Copia: Obligado Tributario Emisor',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: smallFontSize),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'La factura es beneficio de todos, ¡exíjala!',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: smallFontSize,
              ),
            ),
            pw.SizedBox(height: 10),
          ],
        );
      },
    ),
  );

  return pdf.save();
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

pw.Widget _buildTicketTotalRow(
  String label,
  String value,
  double fontSize, {
  bool bold = false,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 0.5),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
        pw.Text(
          value,
          textAlign: pw.TextAlign.right,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}
