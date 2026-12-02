part of '../purchase_entry_list_web_screen.dart';

class _ListHeaderSection extends StatefulWidget {
  const _ListHeaderSection();

  @override
  State<_ListHeaderSection> createState() => _ListHeaderSectionState();
}

class _ListHeaderSectionState extends State<_ListHeaderSection> {
  late final TextEditingController _docNumberController;
  late final TextEditingController _supplierDocNumberController;
  DateTime? _startDate;
  DateTime? _endDate;
  String _status = 'all';
  String _paymentType = 'all';
  SupplierInDb? _selectedSupplier;
  int _clearGeneration = 0;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<ReadPurchaseEntriesCubit>();
    _startDate = cubit.startDate;
    _endDate = cubit.endDate;
    _status = cubit.status ?? 'all';
    _paymentType = cubit.paymentType ?? 'all';
    _docNumberController = TextEditingController(text: cubit.docNumber ?? '');
    _supplierDocNumberController =
        TextEditingController(text: cubit.supplierDocNumber ?? '');
  }

  @override
  void dispose() {
    _docNumberController.dispose();
    _supplierDocNumberController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final docNumber = _docNumberController.text.trim();
    final supplierDocNumber = _supplierDocNumberController.text.trim();
    context.read<ReadPurchaseEntriesCubit>().applyFilters(
          startDate: _startDate,
          endDate: _endDate,
          status: _status == 'all' ? null : _status,
          paymentType: _paymentType == 'all' ? null : _paymentType,
          supplierId: _selectedSupplier?.id,
          docNumber: docNumber.isEmpty ? null : docNumber,
          supplierDocNumber:
              supplierDocNumber.isEmpty ? null : supplierDocNumber,
        );
  }

  void _clearFilters() {
    final cubit = context.read<ReadPurchaseEntriesCubit>();
    final today = DateTimeTool.getTodayMidnight();
    _docNumberController.clear();
    _supplierDocNumberController.clear();
    setState(() {
      _startDate = today.subtract(const Duration(days: 29));
      _endDate = today;
      _status = 'all';
      _paymentType = 'all';
      _selectedSupplier = null;
      _clearGeneration++;
    });
    cubit.clearFilters();
  }

  Future<void> _selectSupplier() async {
    final supplier = await showSupplierSelectionDialog(context);
    if (!mounted || supplier == null) return;
    setState(() => _selectedSupplier = supplier);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: DatePickerListTile(
                    key: ValueKey(
                      'start_${_startDate?.millisecondsSinceEpoch}_$_clearGeneration',
                    ),
                    defaultDate: _startDate,
                    title: 'Fecha inicio',
                    onSelected: (value) => setState(() => _startDate = value),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: DatePickerListTile(
                    key: ValueKey(
                      'end_${_endDate?.millisecondsSinceEpoch}_$_clearGeneration',
                    ),
                    defaultDate: _endDate,
                    title: 'Fecha fin',
                    onSelected: (value) => setState(() => _endDate = value),
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('status_${_status}_$_clearGeneration'),
                    initialValue: _status,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Estado',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Todos')),
                      DropdownMenuItem(
                        value: 'pending',
                        child: Text('Pendiente'),
                      ),
                      DropdownMenuItem(
                        value: 'approved',
                        child: Text('Aprobada'),
                      ),
                      DropdownMenuItem(
                        value: 'cancelled',
                        child: Text('Cancelada'),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _status = value ?? 'all'),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(
                      'payment_${_paymentType}_$_clearGeneration',
                    ),
                    initialValue: _paymentType,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de pago',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Todos')),
                      DropdownMenuItem(value: 'cash', child: Text('Contado')),
                      DropdownMenuItem(value: 'credit', child: Text('Crédito')),
                    ],
                    onChanged: (value) =>
                        setState(() => _paymentType = value ?? 'all'),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: OutlinedButton.icon(
                    onPressed: _selectSupplier,
                    icon: const Icon(Icons.storefront_outlined, size: 18),
                    label: Text(
                      _selectedSupplier?.name ?? 'Proveedor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _docNumberController,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'N° compra',
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    onSubmitted: (_) => _applyFilters(),
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _supplierDocNumberController,
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'N° factura',
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                    onSubmitted: (_) => _applyFilters(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                SecondaryMenuButton(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                  label: const Text('Limpiar'),
                ),
                PrimaryMenuButton(
                  onPressed: _applyFilters,
                  icon: const Icon(Icons.filter_alt_rounded, size: 18),
                  label: const Text('Filtrar'),
                ),
                PrimaryMenuButton(
                  backgroundColor: AppThemeTokens.indigo,
                  foregroundColor: Colors.white,
                  onPressed: () =>
                      context.pushNamed(RouteNames.purchaseEntryCreate),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Nueva Compra'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
