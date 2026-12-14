import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Construye un mapa limpio de `fiscalProps` para guardar en el documento del cliente.
Map<String, dynamic> buildCleanHondurasSarClientFiscalProps({
  required HondurasBuyerType buyerType,
  required HondurasBuyerIdType buyerIdType,
  required String buyerIdNumber,
  String exemptPurchaseOrderNumber = '',
  String exoneratedRegistryNumber = '',
  String sagRegistryNumber = '',
}) {
  final idNumber = buyerIdNumber.trim();
  final effectiveIdType = switch (buyerType) {
    HondurasBuyerType.taxpayer =>
      idNumber.isNotEmpty ? HondurasBuyerIdType.rtn : HondurasBuyerIdType.none,
    HondurasBuyerType.exonerated =>
      idNumber.isNotEmpty
          ? (buyerIdType == HondurasBuyerIdType.none
                ? HondurasBuyerIdType.rtn
                : buyerIdType)
          : HondurasBuyerIdType.none,
    HondurasBuyerType.finalConsumer =>
      idNumber.isNotEmpty
          ? (buyerIdType == HondurasBuyerIdType.none
                ? HondurasBuyerIdType.dni
                : buyerIdType)
          : HondurasBuyerIdType.none,
  };

  final map = <String, dynamic>{
    'buyerType': buyerType.apiValue,
    'buyerIdType': effectiveIdType.apiValue,
    if (idNumber.isNotEmpty) 'buyerIdNumber': idNumber,
  };

  if (buyerType == HondurasBuyerType.exonerated) {
    final exemptOrder = exemptPurchaseOrderNumber.trim();
    final exoneratedReg = exoneratedRegistryNumber.trim();
    final sagReg = sagRegistryNumber.trim();
    if (exemptOrder.isNotEmpty) {
      map['exemptPurchaseOrderNumber'] = exemptOrder;
    }
    if (exoneratedReg.isNotEmpty) {
      map['exoneratedRegistryNumber'] = exoneratedReg;
    }
    if (sagReg.isNotEmpty) {
      map['sagRegistryNumber'] = sagReg;
    }
  }

  return map;
}

/// Sección reutilizable para capturar y editar datos fiscales SAR de un cliente.
class HondurasSarClientFiscalSection extends StatefulWidget {
  const HondurasSarClientFiscalSection({
    super.key,
    this.initialFiscalProps,
    this.initialCardId,
    required this.onChanged,
  });

  final Map<String, dynamic>? initialFiscalProps;
  final String? initialCardId;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  State<HondurasSarClientFiscalSection> createState() =>
      _HondurasSarClientFiscalSectionState();
}

class _HondurasSarClientFiscalSectionState
    extends State<HondurasSarClientFiscalSection> {
  static const List<HondurasBuyerIdType> _selectableIdTypes = [
    HondurasBuyerIdType.dni,
    HondurasBuyerIdType.rtn,
    HondurasBuyerIdType.pasaporte,
    HondurasBuyerIdType.carnetResidente,
  ];

  late HondurasBuyerType _buyerType;
  late HondurasBuyerIdType _buyerIdType;
  late final TextEditingController _idNumberController;
  late final TextEditingController _exemptOrderController;
  late final TextEditingController _exoneratedRegistryController;
  late final TextEditingController _sagRegistryController;

  @override
  void initState() {
    super.initState();
    final raw = widget.initialFiscalProps ?? const <String, dynamic>{};
    final parsed = HondurasSarProps.fromMap(raw);

    _buyerType = parsed.buyerType;
    _buyerIdType = parsed.buyerIdType == HondurasBuyerIdType.none
        ? (_buyerType == HondurasBuyerType.taxpayer
              ? HondurasBuyerIdType.rtn
              : HondurasBuyerIdType.dni)
        : parsed.buyerIdType;

    final initialIdNumber = parsed.buyerIdNumber.trim().isNotEmpty
        ? parsed.buyerIdNumber.trim()
        : (widget.initialCardId?.trim() ?? '');

    _idNumberController = TextEditingController(text: initialIdNumber);
    _exemptOrderController = TextEditingController(
      text: parsed.exemptPurchaseOrderNumber,
    );
    _exoneratedRegistryController = TextEditingController(
      text: parsed.exoneratedRegistryNumber,
    );
    _sagRegistryController = TextEditingController(
      text: parsed.sagRegistryNumber,
    );
  }

  @override
  void dispose() {
    _idNumberController.dispose();
    _exemptOrderController.dispose();
    _exoneratedRegistryController.dispose();
    _sagRegistryController.dispose();
    super.dispose();
  }

  void _emitChanged() {
    widget.onChanged(
      buildCleanHondurasSarClientFiscalProps(
        buyerType: _buyerType,
        buyerIdType: _buyerIdType,
        buyerIdNumber: _idNumberController.text,
        exemptPurchaseOrderNumber: _exemptOrderController.text,
        exoneratedRegistryNumber: _exoneratedRegistryController.text,
        sagRegistryNumber: _sagRegistryController.text,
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

  String _buyerTypeLabel(HondurasBuyerType type) {
    switch (type) {
      case HondurasBuyerType.finalConsumer:
        return 'Consumidor Final';
      case HondurasBuyerType.taxpayer:
        return 'Contribuyente (RTN)';
      case HondurasBuyerType.exonerated:
        return 'Exonerado';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Datos Fiscales (Honduras SAR)',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<HondurasBuyerType>(
            key: const ValueKey('sar_buyer_type_dropdown'),
            initialValue: _buyerType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Tipo de comprador',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: HondurasBuyerType.values
                .map(
                  (type) => DropdownMenuItem<HondurasBuyerType>(
                    value: type,
                    child: Text(_buyerTypeLabel(type)),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _buyerType = value;
                if (_buyerType == HondurasBuyerType.taxpayer) {
                  _buyerIdType = HondurasBuyerIdType.rtn;
                }
              });
              _emitChanged();
            },
          ),
          const SizedBox(height: 10),
          if (_buyerType != HondurasBuyerType.taxpayer) ...[
            DropdownButtonFormField<HondurasBuyerIdType>(
              key: const ValueKey('sar_buyer_id_type_dropdown'),
              initialValue: _selectableIdTypes.contains(_buyerIdType)
                  ? _buyerIdType
                  : HondurasBuyerIdType.dni,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tipo de identificación',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: _selectableIdTypes
                  .map(
                    (type) => DropdownMenuItem<HondurasBuyerIdType>(
                      value: type,
                      child: Text(_idTypeLabel(type)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() => _buyerIdType = value);
                _emitChanged();
              },
            ),
            const SizedBox(height: 10),
          ],
          TextFormField(
            key: const ValueKey('sar_buyer_id_number_field'),
            controller: _idNumberController,
            keyboardType: _buyerType == HondurasBuyerType.taxpayer
                ? TextInputType.number
                : TextInputType.text,
            maxLength: _buyerType == HondurasBuyerType.taxpayer ? 14 : null,
            decoration: InputDecoration(
              labelText: _buyerType == HondurasBuyerType.taxpayer
                  ? 'RTN (14 dígitos)'
                  : 'RTN / Número de identificación',
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => _emitChanged(),
          ),
          if (_buyerType == HondurasBuyerType.exonerated) ...[
            const SizedBox(height: 10),
            TextFormField(
              key: const ValueKey('sar_exempt_order_field'),
              controller: _exemptOrderController,
              decoration: const InputDecoration(
                labelText: 'N.º Orden de Compra Exenta',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _emitChanged(),
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: const ValueKey('sar_exonerated_registry_field'),
              controller: _exoneratedRegistryController,
              decoration: const InputDecoration(
                labelText: 'N.º Constancia de Registro de Exonerados',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _emitChanged(),
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: const ValueKey('sar_sag_registry_field'),
              controller: _sagRegistryController,
              decoration: const InputDecoration(
                labelText: 'N.º Registro SAG',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => _emitChanged(),
            ),
          ],
        ],
      ),
    );
  }
}
