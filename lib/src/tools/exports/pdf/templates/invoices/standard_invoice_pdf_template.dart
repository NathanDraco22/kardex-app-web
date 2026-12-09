import 'package:kardex_app_front/src/tools/cache/image_bytes_resolver.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/pdf_template.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class StandardInvoicePdfTemplate implements PdfTemplate {
  final InvoiceInDb invoice;
  final BranchInDb branch;
  final InvoiceDisplayConfig? displayConfig;
  final List<DevolutionInDb> devolutions;
  final List<CreditNoteInDb> creditNotes;

  StandardInvoicePdfTemplate({
    required this.invoice,
    required this.branch,
    this.displayConfig,
    this.devolutions = const [],
    this.creditNotes = const [],
  });

  InvoiceDisplayConfig get _effectiveDisplayConfig =>
      displayConfig ?? BaseInvoice.displayConfig;

  @override
  Future<pw.Document> buildDocument() async {
    await branch.resolveLogoBytes();
    final doc = await PdfTheme.newDocument();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildHeader(),
            pw.Divider(color: PdfColors.grey400),
            _buildTableSection(),
            pw.Divider(color: PdfColors.grey400),
            _buildTotals(),
          ];
        },
      ),
    );

    return doc;
  }

  pw.Widget _buildHeader() {
    final branchImage = branch.image;
    String clientLabel = "${invoice.clientId} - ${invoice.clientInfo.name}";
    if (invoice.clientId == "SALE_CLIENT") {
      clientLabel = invoice.clientInfo.name;
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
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
                      width: 60,
                      height: 60,
                    ),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          branch.name,
                          style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                        ),
                        if (branch.formattedRuc != null) ...[
                          pw.SizedBox(height: 2),
                          pw.Text(
                            branch.formattedRuc!,
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                          ),
                        ],
                        pw.SizedBox(height: 4),
                        pw.Text(
                          branch.address,
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          "Tel: ${branch.phone} | Email: ${branch.email}",
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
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
                pw.Text(
                  "FACTURA",
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18, color: PdfColors.blue800),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  "No. ${invoice.docNumber}",
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  "${DateTimeTool.formatddMMyy(invoice.createdAt)} ${DateTimeTool.formatHHmm(invoice.createdAt)}",
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            border: pw.Border.all(color: PdfColors.grey300),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      "CLIENTE",
                      style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.grey600),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      clientLabel,
                      style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                    ),
                    if (invoice.clientInfo.location != null && invoice.clientInfo.location!.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        "${invoice.clientInfo.location}",
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                    if (invoice.clientInfo.address != null && invoice.clientInfo.address!.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        "${invoice.clientInfo.address}",
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                    ],
                    pw.SizedBox(height: 4),
                    pw.Text(
                      "Vendedor: ${invoice.createdBy.name}",
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    "DETALLES",
                    style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.grey600),
                  ),
                  pw.SizedBox(height: 4),
                  _buildPaymentType(),
                  if (invoice.orderInfo != null) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      "Pedido No. ${invoice.orderInfo!.docNumber}",
                      style: const pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blueGrey800,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      "Fecha Ped: ${DateTimeTool.formatddMMyy(invoice.orderInfo!.createdAt)}",
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    if (_effectiveDisplayConfig.showOrderCreator &&
                        invoice.orderInfo!.createdBy.name.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        "Tomado por: ${invoice.orderInfo!.createdBy.name}",
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                      ),
                    ],
                  ],
                  if (_effectiveDisplayConfig.showOrderCreator &&
                      invoice.invoicedBy != null &&
                      invoice.invoicedBy!.name.trim().isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      "Facturado por: ${invoice.invoicedBy!.name}",
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                  ],
                  if (invoice.description.isNotEmpty) ...[
                    pw.SizedBox(height: 2),
                    pw.Text(
                      "Observación: ${invoice.description}",
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildPaymentType() {
    final label = pw.Text(
      invoice.paymentType.typeLabel,
      style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
    );

    if (invoice.paymentType == PaymentType.card || invoice.paymentType == PaymentType.transfer) {
      return pw.Row(
        children: [
          label,
          pw.Text(
            " - Ref: ${invoice.bankReference}",
            style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ],
      );
    }

    return label;
  }

  pw.Widget _buildTableSection() {
    final itemReturnStatuses = _effectiveDisplayConfig.showReturns
        ? InvoiceReturnsSummaryPolicy.computeItemStatuses(
            saleItems: invoice.saleItems,
            confirmedDevolutions: devolutions,
            approvedCreditNotes: creditNotes,
          )
        : const <InvoiceItemReturnStatus>[];

    return pw.Column(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 8),
          child: pw.Row(
            children: [
              pw.Expanded(
                flex: 4,
                child: pw.Text("Producto", style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              ),
              pw.Expanded(
                flex: 1,
                child: pw.Text(
                  "Cant.",
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  "Precio",
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.Text(
                  "Total",
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        ...List.generate(invoice.saleItems.length, (index) {
          final saleItem = invoice.saleItems[index];
          final returnStatus = index < itemReturnStatuses.length
              ? itemReturnStatuses[index]
              : InvoiceItemReturnStatus.none;
          final isFullyReturned = returnStatus.isFullyReturned;
          final returnedTextStyle = pw.TextStyle(
            fontSize: 12,
            color: isFullyReturned ? PdfColors.grey600 : null,
            decoration:
                isFullyReturned ? pw.TextDecoration.lineThrough : null,
          );
          final isOdd = index % 2 != 0;
          return pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            color: isOdd ? PdfColors.white : PdfColors.grey100,
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 4,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(saleItem.product.name, style: returnedTextStyle),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        saleItem.displayUnitName,
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey600,
                          decoration: isFullyReturned
                              ? pw.TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      if (returnStatus.hasReturned)
                        pw.Text(
                          isFullyReturned
                              ? "Devuelto"
                              : "Devuelto parcial: ${returnStatus.formattedReturnedQuantity} ${saleItem.displayUnitName}",
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.deepOrange800,
                          ),
                        ),
                      ...saleItem
                          .trackingDetailLines(
                            uniqueIdLabel: _effectiveDisplayConfig.saleUniqueIdLabel,
                            showExpirationAndBatch:
                                _effectiveDisplayConfig.showExpirationAndBatch,
                            showUniqueId: _effectiveDisplayConfig.showUniqueId,
                          )
                          .map(
                            (line) => pw.Text(
                              line,
                              style: const pw.TextStyle(
                                fontSize: 9,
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
                        saleItem.formattedDisplayQuantity,
                        textAlign: pw.TextAlign.center,
                        style: returnedTextStyle,
                      ),
                      if (saleItem.bonQuantity > 0)
                        pw.Text(
                          "+ ${saleItem.formattedDisplayBonQuantity} bonif.",
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey600,
                            decoration: isFullyReturned
                                ? pw.TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    NumberFormatter.convertFromCentsToDouble(saleItem.displayUnitPrice).toString(),
                    textAlign: pw.TextAlign.center,
                    style: returnedTextStyle,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    NumberFormatter.convertFromCentsToDouble(saleItem.subTotal).toString(),
                    textAlign: pw.TextAlign.center,
                    style: returnedTextStyle,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  pw.Widget _buildTotals() {
    final itemDiscounts = invoice.effectiveItemDiscounts;
    final invoiceDiscount = invoice.invoiceDiscount;
    final totalDiscount = invoice.totalDiscount;
    final pctLabel =
        invoice.discountType == DiscountType.percentage && invoice.discountValue > 0
            ? '${invoice.discountValue}%'
            : DiscountType.formatEquivalentPercentage(
                discountAmount: invoiceDiscount,
                baseAmount: invoice.itemsNetTotal,
              );
    final invoiceDiscountTag = pctLabel.isNotEmpty ? ' ($pctLabel)' : '';
    final invoiceSubTotal = invoice.itemsSubTotal;
    final secondaryTotal = NumberFormatter.convertInvoiceTotalToSecondaryMoney(invoice.total);
    final secondaryCurrency = NumberFormatter.secondaryCurrency;

    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          if (_effectiveDisplayConfig.showItemsSummary) ...[
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text(
                  "Total de ítems:",
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    "${invoice.totalItemsCount}",
                    style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 2),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text(
                  "Total cantidad:",
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    invoice.formattedTotalItemsQuantity,
                    style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 6),
          ],
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Text("SubTotal:", style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              pw.SizedBox(
                width: 110,
                child: pw.Text(
                  NumberFormatter.convertToMoneyLike(invoiceSubTotal),
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                  textAlign: pw.TextAlign.right,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          if (invoiceDiscount > 0) ...[
            if (itemDiscounts > 0) ...[
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text("Desc. Productos:", style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  pw.SizedBox(
                    width: 110,
                    child: pw.Text(
                      NumberFormatter.convertToMoneyLike(itemDiscounts),
                      style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 4),
            ],
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text("Desc. Factura$invoiceDiscountTag:", style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(invoiceDiscount),
                    style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ] else
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text("Total Descuento:", style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(totalDiscount),
                    style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          pw.SizedBox(height: 4),
          pw.Container(
            padding: const pw.EdgeInsets.all(4),
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text("Total:", style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    NumberFormatter.convertToMoneyLike(invoice.total),
                    style: const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
          if (secondaryTotal != null && secondaryCurrency != null) ...[
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text(
                  "Total(${secondaryCurrency.code}):",
                  style: const pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 11,
                    color: PdfColors.blueGrey700,
                  ),
                ),
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(
                    secondaryTotal,
                    style: const pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 12,
                      color: PdfColors.blueGrey800,
                    ),
                    textAlign: pw.TextAlign.right,
                  ),
                ),
              ],
            ),
          ],
          ..._buildReturnsTotalsSection(secondaryCurrency?.code),
          if (invoice.paymentDetail != null) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              "Pagó con: ${invoice.paymentDetail!.formatTenderedLabel(NumberFormatter.currency)}",
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            if (invoice.paymentDetail!.changeAmount > 0)
              pw.Text(
                "Cambio: ${invoice.paymentDetail!.formatChangeLabel(NumberFormatter.currency)}",
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
          ],
        ],
      ),
    );
  }

  List<pw.Widget> _buildReturnsTotalsSection(String? secondaryCurrencyCode) {
    if (!_effectiveDisplayConfig.showReturns) return const [];

    final summary = InvoiceReturnsSummaryPolicy.compute(
      invoiceTotal: invoice.total,
      devolutions: devolutions,
      creditNotes: creditNotes,
    );
    if (!summary.hasConfirmedReturns) return const [];

    final netSecondary = NumberFormatter.convertInvoiceTotalToSecondaryMoney(
      summary.netInvoiceTotal,
    );

    return [
      pw.SizedBox(height: 6),
      if (summary.confirmedDevolutions.isNotEmpty)
        _buildReturnSubtotalRow(
          "DEVOL.:",
          summary.confirmedDevolutionsTotal,
          PdfColors.deepOrange800,
        ),
      if (summary.approvedCreditNotes.isNotEmpty)
        _buildReturnSubtotalRow(
          "Notas de Crédito:",
          summary.creditNotesTotal,
          PdfColors.indigo800,
        ),
      pw.SizedBox(height: 4),
      pw.Container(
        padding: const pw.EdgeInsets.all(4),
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Text(
              "Total Neto:",
              style: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 12,
              ),
            ),
            pw.SizedBox(
              width: 110,
              child: pw.Text(
                NumberFormatter.convertToMoneyLike(summary.netInvoiceTotal),
                style: const pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 14,
                ),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
      ),
      if (netSecondary != null && secondaryCurrencyCode != null) ...[
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Text(
              "Total Neto($secondaryCurrencyCode):",
              style: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 11,
                color: PdfColors.blueGrey700,
              ),
            ),
            pw.SizedBox(
              width: 110,
              child: pw.Text(
                netSecondary,
                style: const pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                  color: PdfColors.blueGrey800,
                ),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ],
        ),
      ],
    ];
  }

  pw.Widget _buildReturnSubtotalRow(String label, int amount, PdfColor color) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 11,
            color: color,
          ),
        ),
        pw.SizedBox(
          width: 110,
          child: pw.Text(
            "- ${NumberFormatter.convertToMoneyLike(amount)}",
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 11,
              color: color,
            ),
            textAlign: pw.TextAlign.right,
          ),
        ),
      ],
    );
  }
}
