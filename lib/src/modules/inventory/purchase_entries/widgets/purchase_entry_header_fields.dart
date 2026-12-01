import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/tools/input_formatters.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

/// Header compartido de creación/edición de compras.
///
/// En web se monta en dos tarjetas Bento; en móvil en una sola tarjeta.
class PurchaseEntryHeaderFields extends StatefulWidget {
  const PurchaseEntryHeaderFields({
    super.key,
    required this.viewController,
    required this.isEditing,
    this.compact = false,
  });

  final PurchaseEntryViewController viewController;
  final bool isEditing;
  final bool compact;

  @override
  State<PurchaseEntryHeaderFields> createState() =>
      _PurchaseEntryHeaderFieldsState();
}

class _PurchaseEntryHeaderFieldsState extends State<PurchaseEntryHeaderFields> {
  late final TextEditingController _supplierDocController;
  late final TextEditingController _invoiceDiscountController;
  late final TextEditingController _additionalDiscountController;
  late final TextEditingController _observationsController;

  PurchaseEntryViewController get viewController => widget.viewController;

  @override
  void initState() {
    super.initState();
    _supplierDocController = TextEditingController(
      text: viewController.supplierDocNumber,
    );
    _invoiceDiscountController = TextEditingController(
      text: _formatPercent(viewController.invoiceDiscountPercent),
    );
    _additionalDiscountController = TextEditingController(
      text: _formatPercent(viewController.additionalDiscountPercent),
    );
    _observationsController = TextEditingController(
      text: viewController.observations,
    );
  }

  @override
  void dispose() {
    _supplierDocController.dispose();
    _invoiceDiscountController.dispose();
    _additionalDiscountController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  String _formatPercent(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSupplierField(),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (widget.isEditing)
                    Expanded(
                      child: TitleTextField(
                        title: 'N° Compra',
                        initialValue: viewController.docNumber ?? '',
                        readOnly: true,
                      ),
                    ),
                  if (widget.isEditing) const SizedBox(width: 8),
                  Expanded(child: _buildSupplierDocField()),
                ],
              ),
              const SizedBox(height: 8),
              _buildDateField(),
              const SizedBox(height: 8),
              _buildPaymentTypeField(),
              const SizedBox(height: 8),
              _buildSwitches(),
              if (viewController.policy.allowsInvoiceDiscount ||
                  viewController.policy.allowsAdditionalDiscount) ...[
                const SizedBox(height: 8),
                _buildDiscountsFields(),
              ],
              const SizedBox(height: 8),
              _buildObservationsField(),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        SizedBox(
          width: 380,
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSupplierField(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (widget.isEditing)
                        Expanded(
                          child: TitleTextField(
                            title: 'N° Compra',
                            initialValue: viewController.docNumber ?? '',
                            readOnly: true,
                          ),
                        ),
                      if (widget.isEditing) const SizedBox(width: 8),
                      Expanded(child: _buildSupplierDocField()),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildDateField()),
                      const SizedBox(width: 8),
                      Expanded(child: _buildPaymentTypeField()),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSwitches(),
                  if (viewController.policy.allowsInvoiceDiscount ||
                      viewController.policy.allowsAdditionalDiscount) ...[
                    const SizedBox(height: 8),
                    _buildDiscountsFields(),
                  ],
                  const SizedBox(height: 8),
                  _buildObservationsField(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSupplierField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Proveedor', textAlign: TextAlign.left),
        const SizedBox(height: 6),
        CustomAutocompleteTextfield<SupplierInDb>(
          initValue: viewController.selectedSupplier,
          onClose: (value) => viewController.selectedSupplier = value,
          titleBuilder: (value) => value.name,
          onSearch: (value) async {
            try {
              return await context
                  .read<SuppliersRepository>()
                  .searchSupplierByKeyword(value);
            } catch (_) {
              return [];
            }
          },
          suggestionBuilder: (value, close) {
            return ListView.builder(
              itemCount: value.length,
              itemBuilder: (context, index) {
                final supplier = value[index];
                return ListTile(
                  title: Text(supplier.name),
                  subtitle: supplier.cardId == null
                      ? null
                      : Text('RUC: ${supplier.cardId}'),
                  onTap: () {
                    viewController.selectedSupplier = supplier;
                    close(supplier);
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildSupplierDocField() {
    return TitleTextField(
      title: 'N° Factura proveedor',
      controller: _supplierDocController,
      onChanged: (value) => viewController.supplierDocNumber = value,
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Fecha Doc'),
        const SizedBox(height: 6),
        DateFieldSelector(
          initDate: viewController.docDate,
          onSelectedDate: (value) => viewController.docDate = value,
        ),
      ],
    );
  }

  Widget _buildPaymentTypeField() {
    return DropdownButtonFormField<PurchasePaymentType>(
      key: ValueKey('payment_${viewController.paymentType.name}'),
      initialValue: viewController.paymentType,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Tipo de pago',
        border: OutlineInputBorder(),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
      items: const [
        DropdownMenuItem(
          value: PurchasePaymentType.cash,
          child: Text('Contado'),
        ),
        DropdownMenuItem(
          value: PurchasePaymentType.credit,
          child: Text('Crédito'),
        ),
      ],
      onChanged: (value) {
        if (value == null) return;
        viewController.paymentType = value;
      },
    );
  }

  Widget _buildSwitches() {
    return Row(
      children: [
        Expanded(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: widget.compact,
            title: const Text(
              'Kárdex',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            subtitle: const Text(
              'Sugerido; se confirma al aprobar',
              style: TextStyle(fontSize: 11),
            ),
            value: viewController.useKardex,
            onChanged: (value) => viewController.useKardex = value,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: widget.compact,
            title: const Text(
              'Gastos / CxP',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            subtitle: const Text(
              'Registrar al aprobar',
              style: TextStyle(fontSize: 11),
            ),
            value: viewController.registerAsExpense,
            onChanged: (value) => viewController.registerAsExpense = value,
          ),
        ),
      ],
    );
  }

  Widget _buildDiscountsFields() {
    return Row(
      children: [
        if (viewController.policy.allowsInvoiceDiscount)
          Expanded(
            child: TitleTextField(
              title: 'Desc. factura (%)',
              controller: _invoiceDiscountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [DecimalTextInputFormatter()],
              onChanged: (value) {
                viewController.invoiceDiscountPercent =
                    double.tryParse(value.replaceAll(',', '.')) ?? 0;
              },
            ),
          ),
        if (viewController.policy.allowsInvoiceDiscount &&
            viewController.policy.allowsAdditionalDiscount)
          const SizedBox(width: 8),
        if (viewController.policy.allowsAdditionalDiscount)
          Expanded(
            child: TitleTextField(
              title: 'Desc. adicional / pronto pago (%)',
              controller: _additionalDiscountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [DecimalTextInputFormatter()],
              onChanged: (value) {
                viewController.additionalDiscountPercent =
                    double.tryParse(value.replaceAll(',', '.')) ?? 0;
              },
            ),
          ),
      ],
    );
  }

  Widget _buildObservationsField() {
    return TitleTextField(
      title: 'Observaciones',
      controller: _observationsController,
      maxLines: widget.compact ? 2 : 1,
      onChanged: (value) => viewController.observations = value,
    );
  }
}
