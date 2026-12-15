import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/widgets/dialogs/fiscal/honduras_sar_client_fiscal_section.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class HondurasBuyerCaptureResult {
  final InvoiceFiscalData fiscalData;
  final ClientInfo updatedClientInfo;

  const HondurasBuyerCaptureResult({
    required this.fiscalData,
    required this.updatedClientInfo,
  });
}

Future<HondurasBuyerCaptureResult?> showHondurasSarBuyerDialog(
  BuildContext context, {
  required int totalCents,
  int? exoneratedTotalCents,
  required ClientInfo initialClientInfo,
  String? clientId,
  String documentType = '01',
}) {
  return showDialog<HondurasBuyerCaptureResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _HondurasSarBuyerDialog(
      totalCents: totalCents,
      exoneratedTotalCents: exoneratedTotalCents,
      initialClientInfo: initialClientInfo,
      clientId: clientId,
      documentType: documentType,
    ),
  );
}

int projectFiscalTotalIfNeeded({
  required List<SaleItem> items,
  required int fallbackTotal,
  int invoiceDiscount = 0,
}) {
  if (!getIt.isRegistered<AppSettingsCubit>()) {
    return fallbackTotal;
  }
  final fiscalPolicy = getIt<AppSettingsCubit>().policy.fiscalPolicy;
  if (fiscalPolicy.regime == FiscalRegime.hondurasSar &&
      !fiscalPolicy.pricesIncludeTax) {
    return const HondurasSarTaxPolicy(pricesIncludeTax: false)
        .projectTotalCents(items, invoiceDiscount: invoiceDiscount);
  }
  return fallbackTotal;
}

Future<CreateInvoice?> applyHondurasSarBuyerCaptureIfNeeded(
  BuildContext context,
  CreateInvoice invoice, {
  String documentType = '01',
}) async {
  if (!getIt.isRegistered<AppSettingsCubit>()) {
    return invoice;
  }
  final fiscalPolicy = getIt<AppSettingsCubit>().policy.fiscalPolicy;
  if (fiscalPolicy.regime != FiscalRegime.hondurasSar) {
    return invoice;
  }
  final int totalCents;
  final int? exoneratedTotalCents;
  if (!fiscalPolicy.pricesIncludeTax) {
    const taxPolicy = HondurasSarTaxPolicy(pricesIncludeTax: false);
    totalCents = taxPolicy.projectTotalCents(
      invoice.saleItems,
      invoiceDiscount: invoice.invoiceDiscount,
    );
    exoneratedTotalCents = taxPolicy.projectTotalCents(
      invoice.saleItems,
      invoiceDiscount: invoice.invoiceDiscount,
      isExonerated: true,
    );
  } else {
    totalCents = invoice.total;
    exoneratedTotalCents = null;
  }
  final result = await showHondurasSarBuyerDialog(
    context,
    totalCents: totalCents,
    exoneratedTotalCents: exoneratedTotalCents,
    initialClientInfo: invoice.clientInfo,
    clientId: invoice.clientId,
    documentType: documentType,
  );
  if (result == null) return null;
  return invoice.copyWith(
    clientInfo: result.updatedClientInfo,
    fiscalData: result.fiscalData,
  );
}

class _HondurasSarBuyerDialog extends StatefulWidget {
  final int totalCents;
  final int? exoneratedTotalCents;
  final ClientInfo initialClientInfo;
  final String? clientId;
  final String documentType;

  const _HondurasSarBuyerDialog({
    required this.totalCents,
    this.exoneratedTotalCents,
    required this.initialClientInfo,
    this.clientId,
    required this.documentType,
  });

  @override
  State<_HondurasSarBuyerDialog> createState() =>
      _HondurasSarBuyerDialogState();
}

class _HondurasSarBuyerDialogState extends State<_HondurasSarBuyerDialog> {
  static const List<HondurasBuyerIdType> _finalConsumerIdTypes = [
    HondurasBuyerIdType.dni,
    HondurasBuyerIdType.pasaporte,
    HondurasBuyerIdType.carnetResidente,
    HondurasBuyerIdType.rtn,
  ];

  HondurasBuyerType _buyerType = HondurasBuyerType.finalConsumer;
  HondurasBuyerIdType _buyerIdType = HondurasBuyerIdType.dni;
  bool _saveToClient = true;

  late final TextEditingController _nameController;
  late final TextEditingController _idNumberController;
  late final TextEditingController _exemptOrderController;
  late final TextEditingController _exoneratedRegistryController;
  late final TextEditingController _sagRegistryController;

  String? _errorMessage;

  bool get _isRegisteredClient {
    final id = widget.clientId?.trim() ?? '';
    return id.isNotEmpty && id != 'SALE_CLIENT';
  }

  int get _effectiveTotalCents =>
      _buyerType == HondurasBuyerType.exonerated &&
              widget.exoneratedTotalCents != null
          ? widget.exoneratedTotalCents!
          : widget.totalCents;

  bool get _requiresFinalConsumerId =>
      widget.totalCents > kHondurasFinalConsumerIdThresholdCents;

  @override
  void initState() {
    super.initState();
    final initialProps = HondurasSarProps.fromMap(
      widget.initialClientInfo.fiscalProps,
    );
    _buyerType = initialProps.buyerType;
    if (initialProps.buyerIdType != HondurasBuyerIdType.none) {
      _buyerIdType = initialProps.buyerIdType;
    } else if (_buyerType == HondurasBuyerType.taxpayer) {
      _buyerIdType = HondurasBuyerIdType.rtn;
    }

    final initialName = widget.initialClientInfo.name.trim();
    final resolvedInitialName =
        (_buyerType == HondurasBuyerType.finalConsumer &&
                (initialName.isEmpty ||
                    initialName.toLowerCase() == 'sin cliente'))
            ? 'CONSUMIDOR FINAL'
            : widget.initialClientInfo.name;
    _nameController = TextEditingController(
      text: resolvedInitialName,
    );
    final initialIdNumber = initialProps.buyerIdNumber.trim().isNotEmpty
        ? initialProps.buyerIdNumber.trim()
        : (widget.initialClientInfo.cardId ?? '');
    _idNumberController = TextEditingController(
      text: initialIdNumber,
    );
    _exemptOrderController = TextEditingController(
      text: initialProps.exemptPurchaseOrderNumber,
    );
    _exoneratedRegistryController = TextEditingController(
      text: initialProps.exoneratedRegistryNumber,
    );
    _sagRegistryController = TextEditingController(
      text: initialProps.sagRegistryNumber,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idNumberController.dispose();
    _exemptOrderController.dispose();
    _exoneratedRegistryController.dispose();
    _sagRegistryController.dispose();
    super.dispose();
  }

  HondurasBuyerIdType _effectiveBuyerIdType() {
    switch (_buyerType) {
      case HondurasBuyerType.finalConsumer:
        return _requiresFinalConsumerId
            ? _buyerIdType
            : HondurasBuyerIdType.none;
      case HondurasBuyerType.taxpayer:
        return HondurasBuyerIdType.rtn;
      case HondurasBuyerType.exonerated:
        return _idNumberController.text.trim().isNotEmpty
            ? HondurasBuyerIdType.rtn
            : HondurasBuyerIdType.none;
    }
  }

  String _effectiveBuyerIdNumber() {
    if (_buyerType == HondurasBuyerType.finalConsumer &&
        !_requiresFinalConsumerId) {
      return '';
    }
    return _idNumberController.text.trim();
  }

  Future<void> _onConfirm() async {
    final buyerName = _nameController.text.trim();
    final effectiveIdType = _effectiveBuyerIdType();
    final effectiveIdNumber = _effectiveBuyerIdNumber();
    final exemptOrder = _buyerType == HondurasBuyerType.exonerated
        ? _exemptOrderController.text.trim()
        : '';
    final exoneratedRegistry = _buyerType == HondurasBuyerType.exonerated
        ? _exoneratedRegistryController.text.trim()
        : '';
    final sagRegistry = _buyerType == HondurasBuyerType.exonerated
        ? _sagRegistryController.text.trim()
        : '';

    final validation = HondurasSarValidationPolicy.validateBuyer(
      buyerType: _buyerType,
      totalCents: _effectiveTotalCents,
      buyerName: buyerName,
      buyerIdType: effectiveIdType,
      buyerIdNumber: effectiveIdNumber,
      exemptPurchaseOrder: exemptOrder,
      exoneratedRegistry: exoneratedRegistry,
      sagRegistry: sagRegistry,
    );

    if (!validation.allowed) {
      setState(() {
        _errorMessage = validation.reason ?? 'Datos fiscales inválidos.';
      });
      return;
    }

    final sarProps = HondurasSarProps(
      buyerType: _buyerType,
      buyerIdType: effectiveIdType,
      buyerIdNumber: effectiveIdNumber,
      exemptPurchaseOrderNumber: exemptOrder,
      exoneratedRegistryNumber: exoneratedRegistry,
      sagRegistryNumber: sagRegistry,
    );

    final fiscalData = InvoiceFiscalData(
      country: 'HN',
      regime: 'hondurasSar',
      documentType: widget.documentType,
      props: sarProps.toMap(),
    );

    final clientFiscalProps = buildCleanHondurasSarClientFiscalProps(
      buyerType: _buyerType,
      buyerIdType: effectiveIdType,
      buyerIdNumber: effectiveIdNumber,
      exemptPurchaseOrderNumber: exemptOrder,
      exoneratedRegistryNumber: exoneratedRegistry,
      sagRegistryNumber: sagRegistry,
    );

    final updatedClientInfo = ClientInfo(
      name: buyerName.isEmpty ? widget.initialClientInfo.name : buyerName,
      group: widget.initialClientInfo.group,
      cardId: effectiveIdNumber.isNotEmpty
          ? effectiveIdNumber
          : widget.initialClientInfo.cardId,
      phone: widget.initialClientInfo.phone,
      address: widget.initialClientInfo.address,
      location: widget.initialClientInfo.location,
      email: widget.initialClientInfo.email,
      fiscalProps: clientFiscalProps,
    );

    if (_isRegisteredClient && _saveToClient) {
      try {
        await context.read<ClientsRepository>().updateClientById(
          widget.clientId!.trim(),
          UpdateClient(fiscalProps: clientFiscalProps),
        );
      } catch (_) {
        // Silencioso: no bloquea la facturación si falla la persistencia auxiliar.
      }
    }

    if (!mounted) return;
    Navigator.of(context).pop(
      HondurasBuyerCaptureResult(
        fiscalData: fiscalData,
        updatedClientInfo: updatedClientInfo,
      ),
    );
  }

  String _idTypeLabel(HondurasBuyerIdType type) {
    switch (type) {
      case HondurasBuyerIdType.dni:
        return 'DNI';
      case HondurasBuyerIdType.pasaporte:
        return 'Pasaporte';
      case HondurasBuyerIdType.carnetResidente:
        return 'Carnet de Residente';
      case HondurasBuyerIdType.rtn:
        return 'RTN';
      case HondurasBuyerIdType.none:
        return 'Ninguno';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formattedTotal = NumberFormatter.convertToMoneyLike(_effectiveTotalCents);

    return AlertDialog(
      title: const Text('Datos Fiscales del Comprador (SAR)'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Total factura: $formattedTotal',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<HondurasBuyerType>(
                segments: const [
                  ButtonSegment(
                    value: HondurasBuyerType.finalConsumer,
                    label: Text('Consumidor Final'),
                  ),
                  ButtonSegment(
                    value: HondurasBuyerType.taxpayer,
                    label: Text('Contribuyente (RTN)'),
                  ),
                  ButtonSegment(
                    value: HondurasBuyerType.exonerated,
                    label: Text('Exonerado'),
                  ),
                ],
                selected: {_buyerType},
                onSelectionChanged: (selected) {
                  setState(() {
                    _buyerType = selected.first;
                    _errorMessage = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              if (_buyerType == HondurasBuyerType.finalConsumer &&
                  _requiresFinalConsumerId) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.tertiary),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: colorScheme.onTertiaryContainer,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Acuerdo 609-2017: Para ventas mayores a L 10,000.00 a Consumidor Final es obligatorio registrar nombre completo e identificación.',
                          style: TextStyle(
                            color: colorScheme.onTertiaryContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: _buyerType == HondurasBuyerType.finalConsumer &&
                          !_requiresFinalConsumerId
                      ? 'Nombre del comprador'
                      : _buyerType == HondurasBuyerType.finalConsumer
                          ? 'Nombre completo *'
                          : 'Nombre o Razón Social *',
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_buyerType == HondurasBuyerType.finalConsumer &&
                  _requiresFinalConsumerId) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<HondurasBuyerIdType>(
                  initialValue: _buyerIdType,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de documento *',
                    border: OutlineInputBorder(),
                  ),
                  items: _finalConsumerIdTypes
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(_idTypeLabel(type)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _buyerIdType = value;
                      _errorMessage = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _idNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Número de documento *',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              if (_buyerType == HondurasBuyerType.taxpayer) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _idNumberController,
                  keyboardType: TextInputType.number,
                  maxLength: 14,
                  decoration: const InputDecoration(
                    labelText: 'RTN (14 dígitos) *',
                    hintText: '00000000000000',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              if (_buyerType == HondurasBuyerType.exonerated) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _idNumberController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'RTN / Identificación *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _exemptOrderController,
                  decoration: const InputDecoration(
                    labelText: 'N.º Orden de Compra Exenta',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _exoneratedRegistryController,
                  decoration: const InputDecoration(
                    labelText: 'N.º Constancia de Registro de Exonerados',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _sagRegistryController,
                  decoration: const InputDecoration(
                    labelText: 'N.º Registro SAG',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '* Ingresa al menos uno de los tres documentos de exoneración.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (_isRegisteredClient) ...[
                const SizedBox(height: 12),
                CheckboxListTile(
                  key: const ValueKey('sar_save_to_client_checkbox'),
                  value: _saveToClient,
                  onChanged: (value) {
                    setState(() => _saveToClient = value ?? true);
                  },
                  title: const Text('Guardar datos fiscales en el cliente'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: colorScheme.onErrorContainer,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: colorScheme.onErrorContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _onConfirm,
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}
