import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/printers/invoice_printer.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_app_front/src/tools/printers/print_manager.dart';
import 'package:kardex_app_front/src/tools/exports/pdf/templates/single_invoice_template.dart';
import 'package:kardex_app_front/src/tools/exports/pdf_export_tool.dart';
import 'package:kardex_app_front/src/tools/row_color_tool.dart';
import 'package:kardex_app_front/widgets/design_system/design_system.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/adaptive_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/credit_note_viewer.dart';
import 'package:kardex_app_front/widgets/dialogs/viewers/devolution_viewer.dart';
import 'package:kardex_app_front/widgets/gates/gates.dart';

Future<void> showInvoiceViewerDialog(BuildContext context, InvoiceInDb invoice) async {
  final currentBranch = (getIt<AuthCubit>().state as Authenticated).branch;
  final fiscalPolicy = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>().policy.fiscalPolicy
      : null;
  final paperSize = await PrintManager.getLocalPaperSize();
  if (!context.mounted) return;
  await showAdaptiveViewer(
    context: context,
    builder: (context) {
      return _InvoiceViewer(
        invoice: invoice,
        branch: currentBranch,
        paperSize: paperSize,
        fiscalPolicy: fiscalPolicy,
      );
    },
  );
}

Future<void> showInvoiceViewerDialogFromDocNumber(BuildContext context, String docNumber) async {
  final currentBranch = (getIt<AuthCubit>().state as Authenticated).branch;
  final fiscalPolicy = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>().policy.fiscalPolicy
      : null;
  final paperSize = await PrintManager.getLocalPaperSize();
  if (!context.mounted) return;

  await showAdaptiveViewer(
    context: context,
    builder: (context) {
      return FutureBuilder(
        future: context.read<InvoicesRepository>().getInvoiceByDocNumber(docNumber),
        builder: (context, asyncSnapshot) {
          if (asyncSnapshot.connectionState != ConnectionState.done) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (asyncSnapshot.hasError) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(
                child: Text("Error al cargar la factura \n ${asyncSnapshot.error}"),
              ),
            );
          }

          final invoice = asyncSnapshot.data!;

          return _InvoiceViewer(
            invoice: invoice,
            branch: currentBranch,
            paperSize: paperSize,
            fiscalPolicy: fiscalPolicy,
          );
        },
      );
    },
  );
}

Future<void> showInvoiceViewerDialogFromId(BuildContext context, String id) async {
  final currentBranch = (getIt<AuthCubit>().state as Authenticated).branch;
  final fiscalPolicy = getIt.isRegistered<AppSettingsCubit>()
      ? getIt<AppSettingsCubit>().policy.fiscalPolicy
      : null;
  final paperSize = await PrintManager.getLocalPaperSize();
  if (!context.mounted) return;

  await showAdaptiveViewer(
    context: context,
    builder: (context) {
      return FutureBuilder(
        future: context.read<InvoicesRepository>().getInvoiceById(id),
        builder: (context, asyncSnapshot) {
          if (asyncSnapshot.connectionState != ConnectionState.done) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (asyncSnapshot.hasError) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(
                child: Text("Error al cargar la factura \n ${asyncSnapshot.error}"),
              ),
            );
          }

          final invoice = asyncSnapshot.data!;

          return _InvoiceViewer(
            invoice: invoice,
            branch: currentBranch,
            paperSize: paperSize,
            fiscalPolicy: fiscalPolicy,
          );
        },
      );
    },
  );
}

class _InvoiceViewer extends StatelessWidget {
  const _InvoiceViewer({
    required this.invoice,
    required this.branch,
    required this.paperSize,
    this.fiscalPolicy,
  });

  final InvoiceInDb invoice;
  final BranchInDb branch;
  final PaperSize paperSize;
  final FiscalPolicy? fiscalPolicy;

  Future<(List<CreditNoteInDb>, List<DevolutionInDb>)> _loadRelatedReturns(
    BuildContext context,
  ) async {
    Future<List<CreditNoteInDb>> creditNotesFuture = Future.value(const []);
    Future<List<DevolutionInDb>> devolutionsFuture = Future.value(const []);

    try {
      creditNotesFuture = context
          .read<CreditNotesRepository>()
          .getCreditNotesByInvoiceId(invoice.id)
          .catchError((_) => const <CreditNoteInDb>[]);
    } catch (_) {}

    try {
      devolutionsFuture = context
          .read<InvoicesRepository>()
          .getInvoiceDevolutionById(invoice.id)
          .then((res) => res.devolutions)
          .catchError((_) => const <DevolutionInDb>[]);
    } catch (_) {}

    final creditNotes = await creditNotesFuture;
    final devolutions = await devolutionsFuture;
    return (creditNotes, devolutions);
  }

  @override
  Widget build(BuildContext context) {
    final canRequestCancellationBase = !invoice.isCancelled &&
        (invoice.paymentType != PaymentType.credit ||
            (invoice.status == InvoiceStatus.open && invoice.amountPaid == 0));

    return FutureBuilder<(List<CreditNoteInDb>, List<DevolutionInDb>)>(
      future: _loadRelatedReturns(context),
      builder: (context, snapshot) {
        final creditNotes = snapshot.data?.$1 ?? const <CreditNoteInDb>[];
        final devolutions = snapshot.data?.$2 ?? const <DevolutionInDb>[];
        final hasActiveReturns = devolutions.any((d) => d.status != DevolutionStatus.cancelled) ||
            creditNotes.any(
              (cn) =>
                  cn.status != CreditNoteStatus.cancelled &&
                  cn.status != CreditNoteStatus.rejected,
            );
        final canRequestCancellation = canRequestCancellationBase && !hasActiveReturns;

        return Scaffold(
          appBar: AppBar(
            title: Text("Factura #${invoice.docNumber}"),
            actions: [
              if (canRequestCancellation)
                Gate(
                  filters: const [InvoiceCancellationsGateFilter()],
                  child: IconButton(
                    tooltip: "Solicitar anulación",
                    onPressed: () => _showRequestCancellationDialog(context),
                    icon: const Icon(Icons.cancel_schedule_send_outlined),
                  ),
                ),
              IconButton(
                tooltip: "Exportar PDF (A4)",
                onPressed: () async {
                  final template = SingleInvoiceTemplate(
                    invoice: invoice,
                    branch: branch,
                    fiscalPolicy: fiscalPolicy,
                    devolutions: devolutions,
                    creditNotes: creditNotes,
                  );
                  await PdfExportTool.export(
                    template,
                    fileName: "factura_${invoice.docNumber}.pdf",
                  );
                },
                icon: const Icon(Icons.picture_as_pdf),
              ),
              IconButton(
                tooltip: "Compartir Factura",
                onPressed: () => shareInvoice(
                  invoice,
                  branch,
                  paperSize: paperSize,
                  fiscalPolicy: fiscalPolicy,
                  devolutions: devolutions,
                  creditNotes: creditNotes,
                ),
                icon: const Icon(Icons.share),
              ),
              IconButton(
                tooltip: "Imprimir Factura",
                onPressed: () => printInvoice(
                  invoice,
                  branch,
                  paperSize: paperSize,
                  fiscalPolicy: fiscalPolicy,
                  devolutions: devolutions,
                  creditNotes: creditNotes,
                ),
                icon: const Icon(Icons.print),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: InvoiceViewerContent(
                    invoice: invoice,
                    branch: branch,
                    creditNotes: creditNotes,
                    devolutions: devolutions,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showRequestCancellationDialog(BuildContext context) async {
    final authState = getIt<AuthCubit>().state;
    if (authState is! Authenticated) return;

    final repo = context.read<InvoiceCancellationRequestsRepository>();
    final sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RequestInvoiceCancellationDialog(
        invoice: invoice,
        requestedBy: UserInfo(
          id: authState.session.user.id,
          name: authState.session.user.username,
        ),
        repository: repo,
      ),
    );
    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Solicitud de anulación enviada correctamente."),
        ),
      );
    }
  }
}

class _RequestInvoiceCancellationDialog extends StatefulWidget {
  final InvoiceInDb invoice;
  final UserInfo requestedBy;
  final InvoiceCancellationRequestsRepository repository;

  const _RequestInvoiceCancellationDialog({
    required this.invoice,
    required this.requestedBy,
    required this.repository,
  });

  @override
  State<_RequestInvoiceCancellationDialog> createState() =>
      _RequestInvoiceCancellationDialogState();
}

class _RequestInvoiceCancellationDialogState
    extends State<_RequestInvoiceCancellationDialog> {
  final _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _submitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      await widget.repository.createRequest(
        CreateInvoiceCancellationRequest(
          invoiceId: widget.invoice.id,
          reason: _reasonController.text.trim(),
          requestedBy: widget.requestedBy,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        title: Text("Solicitar anulación #${widget.invoice.docNumber}"),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Esta solicitud deberá ser aprobada por un supervisor o administrador antes de anular la factura y revertir el inventario.",
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                autofocus: true,
                enabled: !_submitting,
                decoration: const InputDecoration(
                  labelText: "Motivo de anulación *",
                  hintText: "Ej. Error en productos o método de pago",
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 3) {
                    return "Ingresa un motivo de al menos 3 caracteres.";
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text("Enviar solicitud"),
          ),
        ],
      ),
    );
  }
}

class InvoiceViewerContent extends StatelessWidget {
  const InvoiceViewerContent({
    super.key,
    required this.invoice,
    required this.branch,
    this.creditNotes = const [],
    this.devolutions = const [],
    this.displayConfig,
  });

  final InvoiceInDb invoice;
  final BranchInDb branch;
  final List<CreditNoteInDb> creditNotes;
  final List<DevolutionInDb> devolutions;
  final InvoiceDisplayConfig? displayConfig;

  @override
  Widget build(BuildContext context) {
    final effectiveDisplayConfig = displayConfig ?? BaseInvoice.displayConfig;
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

    final returnsSummary = InvoiceReturnsSummaryPolicy.compute(
      invoiceTotal: invoice.total,
      devolutions: devolutions,
      creditNotes: creditNotes,
    );
    final approvedCreditNotes = returnsSummary.approvedCreditNotes;
    final int creditNotesTotal = returnsSummary.creditNotesTotal;
    final pendingApprovalCreditNotes = returnsSummary.pendingApprovalCreditNotes;
    final confirmedDevolutions = returnsSummary.confirmedDevolutions;
    final int confirmedDevolutionsTotal = returnsSummary.confirmedDevolutionsTotal;
    final pendingDevolutions = returnsSummary.pendingDevolutions;
    final netInvoiceTotal = returnsSummary.netInvoiceTotal;
    final itemReturnStatuses = InvoiceReturnsSummaryPolicy.computeItemStatuses(
      saleItems: invoice.saleItems,
      confirmedDevolutions: confirmedDevolutions,
      approvedCreditNotes: approvedCreditNotes,
    );
    return Column(
      children: [
        if (invoice.isCancelled)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.cancel_outlined, color: Colors.red.shade700, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      "FACTURA ANULADA",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                if (invoice.cancelledBy != null || invoice.cancelledAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (invoice.cancelledBy != null) "Por: ${invoice.cancelledBy!.name}",
                      if (invoice.cancelledAt != null)
                        "${DateTimeTool.formatddMMyy(invoice.cancelledAt!)} ${DateTimeTool.formatHHmm(invoice.cancelledAt!)}",
                    ].join(" • "),
                    style: TextStyle(fontSize: 12, color: Colors.red.shade900),
                  ),
                ],
                if (invoice.cancellationReason != null &&
                    invoice.cancellationReason!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    "Motivo: ${invoice.cancellationReason!}",
                    style: TextStyle(fontSize: 12, color: Colors.red.shade900),
                  ),
                ],
              ],
            ),
          ),
        const Text(
          "Factura",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "No. ${invoice.docNumber}",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Text(
                      DateTimeTool.formatddMMyy(invoice.createdAt),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      DateTimeTool.formatHHmm(invoice.createdAt),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 8),
            Text(
              branch.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            if (branch.formattedRuc != null)
              Text(
                branch.formattedRuc!,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
            if (invoice.fiscalData != null && invoice.fiscalData!.fiscalNumber.isNotEmpty) ...[
              Text(
                "N.º Fiscal: ${invoice.fiscalData!.fiscalNumber}",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (invoice.fiscalData!.regime == 'hondurasSar')
                Builder(
                  builder: (context) {
                    final cai = HondurasSarProps.fromMap(invoice.fiscalData!.props).cai;
                    if (cai.isEmpty) return const SizedBox.shrink();
                    return Text(
                      "CAI: $cai",
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    );
                  },
                ),
            ],
            Builder(
              builder: (context) {
                final label = Text(
                  invoice.paymentType.typeLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                );

                if (<PaymentType>[.card, .transfer].contains(invoice.paymentType)) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label,
                      Text(
                        " - Ref: ${invoice.bankReference}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  );
                }

                return label;
              },
            ),
            if (invoice.bankAccountSnapshot != null)
              Builder(
                builder: (context) {
                  final snap = invoice.bankAccountSnapshot!;
                  final details = <String>[
                    if (snap.holderName.trim().isNotEmpty)
                      'Titular: ${snap.holderName}',
                    if (snap.accountNumber.trim().isNotEmpty)
                      BankAccountPolicy.maskAccountNumber(snap.accountNumber),
                  ].join(' • ');
                  return Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cuenta bancaria: ${snap.bankName} — ${snap.accountName}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        if (details.isNotEmpty)
                          Text(
                            details,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),

            Builder(
              builder: (context) {
                String clientLabel = "${invoice.clientId} - ${invoice.clientInfo.name}";
                if (invoice.clientId == "SALE_CLIENT") {
                  clientLabel = invoice.clientInfo.name;
                }

                return Text(
                  clientLabel,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                );
              },
            ),

            if (invoice.clientInfo.location != null && invoice.clientInfo.location!.isNotEmpty)
              Text(
                "${invoice.clientInfo.location}",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),

            if (invoice.clientInfo.address != null && invoice.clientInfo.address!.isNotEmpty)
              Text(
                "${invoice.clientInfo.address}",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),

            Row(
              children: [
                Text(
                  "Vendedor: ${invoice.createdBy.name}",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),

            if (invoice.orderInfo != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Pedido No. ${invoice.orderInfo!.docNumber}",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.blueGrey.shade800),
                  ),
                  Text(
                    "${DateTimeTool.formatddMMyy(invoice.orderInfo!.createdAt)} ${DateTimeTool.formatHHmm(invoice.orderInfo!.createdAt)}",
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.blueGrey.shade700),
                  ),
                ],
              ),
              if (effectiveDisplayConfig.showOrderCreator &&
                  invoice.orderInfo!.createdBy.name.trim().isNotEmpty)
                Text(
                  "Tomado por: ${invoice.orderInfo!.createdBy.name}",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.blueGrey.shade700),
                ),
            ],
            if (effectiveDisplayConfig.showOrderCreator &&
                invoice.invoicedBy != null &&
                invoice.invoicedBy!.name.trim().isNotEmpty)
              Text(
                "Facturado por: ${invoice.invoicedBy!.name}",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.blueGrey.shade700),
              ),

            if (invoice.description.isNotEmpty)
              Text(
                "Observación: ${invoice.description}",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
          ],
        ),
        const Divider(),
        Flexible(
          flex: 3,
          child: Column(
            children: [
              const SizedBox(
                height: 30,
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        "Producto",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        "Cant.",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        "Precio",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        "Total",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: invoice.saleItems.length,
                  itemBuilder: (context, index) {
                    final saleItem = invoice.saleItems[index];
                    final returnStatus = index < itemReturnStatuses.length
                        ? itemReturnStatuses[index]
                        : InvoiceItemReturnStatus.none;
                    final isFullyReturned = returnStatus.isFullyReturned;
                    final returnedStyle = isFullyReturned
                        ? TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.grey.shade600,
                          )
                        : null;
                    final rowColor = RowColorTool.getRowColor(index);
                    return Container(
                      padding: const EdgeInsets.all(4),
                      color: rowColor,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 4,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.qr_code_rounded,
                                      size: 14,
                                      color: Colors.grey,
                                    ),
                                    Text(
                                      saleItem.product.code ?? "",
                                      style: TextStyle(
                                        color: Colors.grey,
                                        decoration: isFullyReturned
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(saleItem.product.name, style: returnedStyle),
                                Text(
                                  saleItem.displayUnitName,
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                    decoration: isFullyReturned
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                if (returnStatus.hasReturned)
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.orange.shade50,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: Colors.orange.shade300,
                                        ),
                                      ),
                                      child: Text(
                                        isFullyReturned
                                            ? "Devuelto"
                                            : "Devuelto parcial: ${returnStatus.formattedReturnedQuantity} ${saleItem.displayUnitName}",
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.deepOrange.shade800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ...saleItem
                                    .trackingDetailLines(
                                      uniqueIdLabel:
                                          effectiveDisplayConfig.saleUniqueIdLabel,
                                      showExpirationAndBatch:
                                          effectiveDisplayConfig.showExpirationAndBatch,
                                      showUniqueId: effectiveDisplayConfig.showUniqueId,
                                    )
                                    .map(
                                      (line) => Text(
                                        line,
                                        style: const TextStyle(
                                          color: Colors.blueGrey,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  saleItem.formattedDisplayQuantity,
                                  textAlign: TextAlign.center,
                                  style: returnedStyle,
                                ),
                                if (saleItem.bonQuantity > 0)
                                  Text(
                                    "+ ${saleItem.formattedDisplayBonQuantity} bonif.",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 11,
                                      decoration: isFullyReturned
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              NumberFormatter.convertFromCentsToDouble(
                                saleItem.displayUnitPrice,
                              ).toString(),
                              textAlign: TextAlign.center,
                              style: returnedStyle,
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              NumberFormatter.convertFromCentsToDouble(saleItem.subTotal).toString(),
                              textAlign: TextAlign.center,
                              style: returnedStyle,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (effectiveDisplayConfig.showItemsSummary) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            "Total ítems: ${invoice.totalItemsCount}",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            "Total cantidad: ${invoice.formattedTotalItemsQuantity}",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Text(
                          "SubTotal:",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        SizedBox(
                          width: 120,
                          child: Text(
                            NumberFormatter.convertToMoneyLike(invoiceSubTotal),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (invoiceDiscount > 0) ...[
                      if (itemDiscounts > 0) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Text(
                              "Desc. Productos:",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            SizedBox(
                              width: 120,
                              child: Text(
                                NumberFormatter.convertToMoneyLike(itemDiscounts),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            "Desc. Factura$invoiceDiscountTag:",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(
                              NumberFormatter.convertToMoneyLike(invoiceDiscount),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ] else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Text(
                            "Total Descuento:",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(
                              NumberFormatter.convertToMoneyLike(totalDiscount),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    DecoratedBox(
                      decoration: BoxDecoration(color: Colors.grey.shade200),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Text(
                            "Total:",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey),
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(
                              NumberFormatter.convertToMoneyLike(invoice.total),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (confirmedDevolutions.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "Devoluciones:",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.orange.shade800,
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                  color: Colors.orange.shade800,
                                ),
                                tooltip: "Ver Devolución",
                                onPressed: () {
                                  if (confirmedDevolutions.length == 1) {
                                    showDevolutionViewerDialog(context, confirmedDevolutions.first);
                                  } else {
                                    showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text("Devoluciones Confirmadas"),
                                        content: SizedBox(
                                          width: double.maxFinite,
                                          child: ListView.builder(
                                            shrinkWrap: true,
                                            itemCount: confirmedDevolutions.length,
                                            itemBuilder: (_, idx) {
                                              final dev = confirmedDevolutions[idx];
                                              return ListTile(
                                                title: Text("Dev #${dev.docNumber}"),
                                                trailing: Text(NumberFormatter.convertToMoneyLike(dev.total)),
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  showDevolutionViewerDialog(context, dev);
                                                },
                                              );
                                            },
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text("Cerrar"),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(
                              "- ${NumberFormatter.convertToMoneyLike(confirmedDevolutionsTotal)}",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Colors.orange.shade800,
                              ),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (approvedCreditNotes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                "Notas de Crédito:",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppThemeTokens.purple,
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                  color: AppThemeTokens.purple,
                                ),
                                tooltip: "Ver Nota de Crédito",
                                onPressed: () {
                                  if (approvedCreditNotes.length == 1) {
                                    showCreditNoteViewerDialog(context, approvedCreditNotes.first);
                                  } else {
                                    showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text("Notas de Crédito Aprobadas"),
                                        content: SizedBox(
                                          width: double.maxFinite,
                                          child: ListView.builder(
                                            shrinkWrap: true,
                                            itemCount: approvedCreditNotes.length,
                                            itemBuilder: (_, idx) {
                                              final cn = approvedCreditNotes[idx];
                                              return ListTile(
                                                title: Text("NC #${cn.docNumber}"),
                                                trailing: Text(NumberFormatter.convertToMoneyLike(cn.total)),
                                                onTap: () {
                                                  Navigator.pop(ctx);
                                                  showCreditNoteViewerDialog(context, cn);
                                                },
                                              );
                                            },
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text("Cerrar"),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(
                              "- ${NumberFormatter.convertToMoneyLike(creditNotesTotal)}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppThemeTokens.purple,
                              ),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (confirmedDevolutions.isNotEmpty || approvedCreditNotes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppThemeTokens.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Text(
                              "Total Neto:",
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: AppThemeTokens.success,
                              ),
                            ),
                            SizedBox(
                              width: 120,
                              child: Text(
                                NumberFormatter.convertToMoneyLike(netInvoiceTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: AppThemeTokens.success,
                                ),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (pendingDevolutions.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(Icons.schedule_rounded, size: 14, color: Colors.amber.shade900),
                          const SizedBox(width: 4),
                          Text(
                            "Devoluciones pendientes de confirmar: ${pendingDevolutions.length} (no descuenta)",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (pendingApprovalCreditNotes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(Icons.schedule_rounded, size: 14, color: Colors.amber.shade900),
                          const SizedBox(width: 4),
                          Text(
                            "NC pendientes de aprobación: ${pendingApprovalCreditNotes.length} (no descuenta)",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (secondaryTotal != null && secondaryCurrency != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            "Total(${secondaryCurrency.code}):",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Colors.blueGrey.shade700,
                            ),
                          ),
                          SizedBox(
                            width: 120,
                            child: Text(
                              secondaryTotal,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Colors.blueGrey.shade800,
                              ),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (invoice.paymentType == PaymentType.mixed &&
                        invoice.mixedPayments.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            "Desglose de pago:",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (final part in invoice.mixedPayments)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Text(
                                  "${switch (part.method) {
                                    PaymentType.cash => 'Efectivo',
                                    PaymentType.transfer => 'Transf.',
                                    PaymentType.card => 'Tarj.',
                                    _ => part.method.typeLabel,
                                  }}${part.bankReference.isNotEmpty ? ' (${part.bankReference})' : ''}:",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade700,
                                  ),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                              SizedBox(
                                width: 120,
                                child: Text(
                                  NumberFormatter.convertToMoneyLike(part.amount),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (invoice.paymentDetail != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            "Pagó con:",
                            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            invoice.paymentDetail!.formatTenderedLabel(NumberFormatter.currency),
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ],
                      ),
                      if (invoice.paymentDetail!.changeAmount > 0) ...[
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              "Cambio:",
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              invoice.paymentDetail!.formatChangeLabel(NumberFormatter.currency),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
