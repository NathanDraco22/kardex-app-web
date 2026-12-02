import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/form/view_controller.dart';
import 'package:kardex_app_front/src/tools/input_formatters.dart';
import 'package:kardex_app_front/widgets/buttons/elevated_ctrl_button.dart';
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
    this.onSave,
  });

  final PurchaseEntryViewController viewController;
  final bool isEditing;
  final bool compact;
  final VoidCallback? onSave;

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
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSupplierField(),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildDateField()),
                  const SizedBox(width: 8),
                  Expanded(child: _buildPaymentTypeField()),
                ],
              ),
              _buildCreditTermHint(),
              const SizedBox(height: 6),
              _buildExpenseSwitch(dense: true),
              if (viewController.policy.allowsInvoiceDiscount ||
                  viewController.policy.allowsAdditionalDiscount) ...[
                const SizedBox(height: 6),
                _buildDiscountsFields(),
              ],
              const SizedBox(height: 6),
              _buildObservationsField(),
            ],
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 380,
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSupplierField(),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildDateField()),
                      const SizedBox(width: 8),
                      Expanded(child: _buildPaymentTypeField()),
                    ],
                  ),
                  _buildCreditTermHint(),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildWebActionsRow(),
                  const SizedBox(height: 6),
                  _buildExpenseAndDiscountsRow(),
                  const SizedBox(height: 6),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Tipo de pago'),
        const SizedBox(height: 6),
        DropdownButtonFormField<PurchasePaymentType>(
          key: ValueKey('payment_${viewController.paymentType.name}'),
          initialValue: viewController.paymentType,
          isExpanded: true,
          decoration: const InputDecoration(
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
        ),
      ],
    );
  }

  Widget _buildCreditTermHint() {
    final supplier = viewController.selectedSupplier;
    if (viewController.paymentType != PurchasePaymentType.credit ||
        supplier == null ||
        supplier.creditDays <= 0) {
      return const SizedBox.shrink();
    }
    final days = supplier.creditDays;
    final daysLabel = days == 1 ? '1 día' : '$days días';
    final docDate = viewController.docDate;
    final duePart = docDate == null
        ? ''
        : ' · Vence: ${DateTimeTool.formatddMMyy(docDate.add(Duration(days: days)))}';

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 13,
            color: Colors.indigo.shade700,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'Plazo proveedor: $daysLabel$duePart',
              style: TextStyle(
                fontSize: 11.5,
                color: Colors.indigo.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseSwitch({bool dense = false}) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: dense,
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
    );
  }

  Widget _buildWebActionsRow() {
    return Row(
      spacing: 8,
      children: [
        ElevatedCtrlButton(
          hotKey: '4',
          onPressed: () => context.pushNamed('suppliers-catalog'),
          icon: FluentIcons.building_multiple_20_filled,
          label: 'Proveedores',
        ),
        ElevatedCtrlButton(
          hotKey: '5',
          onPressed: () => context.pushNamed('product-list'),
          icon: FluentIcons.cube_12_filled,
          label: 'Productos',
        ),
        const Spacer(),
        ElevatedCtrlButton(
          hotKey: 'G',
          onPressed: viewController.canSave ? widget.onSave : null,
          icon: Icons.save,
          label: 'Guardar Pendiente',
        ),
      ],
    );
  }

  List<Widget> _buildDiscountTextFields({bool compactWidths = false}) {
    Widget wrap(double width, Widget child) {
      return compactWidths ? SizedBox(width: width, child: child) : Expanded(child: child);
    }

    return [
      if (viewController.policy.allowsInvoiceDiscount)
        wrap(
          140,
          TitleTextField(
            title: 'Desc. factura (%)',
            controller: _invoiceDiscountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
        wrap(
          160,
          TitleTextField(
            title: compactWidths
                ? 'Desc. adicional (%)'
                : 'Desc. adicional / pronto pago (%)',
            controller: _additionalDiscountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [DecimalTextInputFormatter()],
            onChanged: (value) {
              viewController.additionalDiscountPercent =
                  double.tryParse(value.replaceAll(',', '.')) ?? 0;
            },
          ),
        ),
    ];
  }

  Widget _buildExpenseAndDiscountsRow() {
    final discountFields = _buildDiscountTextFields(compactWidths: true);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: 200,
          child: _buildExpenseSwitch(dense: true),
        ),
        if (discountFields.isNotEmpty) ...[
          const SizedBox(width: 8),
          ...discountFields,
        ],
        const Spacer(),
      ],
    );
  }

  Widget _buildDiscountsFields() {
    return Row(children: _buildDiscountTextFields());
  }

  Widget _buildObservationsField() {
    return TitleTextField(
      title: 'Observaciones',
      controller: _observationsController,
      maxLines: 2,
      onChanged: (value) => viewController.observations = value,
    );
  }
}
