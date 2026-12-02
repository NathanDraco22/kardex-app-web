import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/cubit/read_purchase_entries_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/detail/purchase_entry_detail_screen.dart';
import 'package:kardex_app_front/src/modules/inventory/purchase_entries/widgets/purchase_entry_list_tile.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/supplier_selection_dialog.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

class PurchaseEntryListMobileScreen extends StatelessWidget {
  const PurchaseEntryListMobileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entradas por Compra'),
        actions: [
          BlocBuilder<ReadPurchaseEntriesCubit, ReadPurchaseEntriesState>(
            builder: (context, state) {
              final isRefreshing =
                  state is ReadPurchaseEntriesSuccess && state.isRefreshing;
              return IconButton(
                tooltip: 'Actualizar',
                onPressed: isRefreshing
                    ? null
                    : () => context.read<ReadPurchaseEntriesCubit>().refresh(),
                icon: const Icon(Icons.refresh_rounded),
              );
            },
          ),
        ],
      ),
      floatingActionButton: Visibility(
        visible: MediaQuery.viewInsetsOf(context).bottom == 0,
        child: FloatingActionButton.extended(
          onPressed: () => context.pushNamed(RouteNames.purchaseEntryCreate),
          icon: const Icon(Icons.add),
          label: const Text('Nueva Compra'),
        ),
      ),
      bottomNavigationBar: const _ListBottomAppBar(),
      body: const _MobileBody(),
    );
  }
}

class _MobileBody extends StatelessWidget {
  const _MobileBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadPurchaseEntriesCubit, ReadPurchaseEntriesState>(
      builder: (context, state) {
        final success =
            state is ReadPurchaseEntriesSuccess ? state : null;

        return RefreshIndicator(
          onRefresh: () =>
              context.read<ReadPurchaseEntriesCubit>().refresh(),
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              final metrics = notification.metrics;
              if (metrics.maxScrollExtent > 0 &&
                  metrics.pixels >= metrics.maxScrollExtent - 200) {
                context.read<ReadPurchaseEntriesCubit>().loadMore();
              }
              return false;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 80),
              children: [
                const _MobileFilters(),
                if (success?.isRefreshing == true ||
                    success?.isLoadingMore == true)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                const SizedBox(height: 10),
                if (state is ReadPurchaseEntriesInitial ||
                    state is ReadPurchaseEntriesLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state is ReadPurchaseEntriesError)
                  AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'No se pudieron cargar las compras',
                    subtitle: state.message,
                    accentColor: AppThemeTokens.danger,
                    actionLabel: 'Reintentar',
                    actionIcon: Icons.refresh_rounded,
                    onAction: () =>
                        context.read<ReadPurchaseEntriesCubit>().refresh(),
                  )
                else if (success != null) ...[
                  if (success.items.isEmpty)
                    AppEmptyState(
                      icon: Icons.shopping_cart_outlined,
                      title: 'Sin compras',
                      subtitle:
                          'No hay compras para los filtros seleccionados.',
                      accentColor: AppThemeTokens.indigo,
                      actionLabel: 'Nueva Compra',
                      actionIcon: Icons.add_rounded,
                      onAction: () =>
                          context.pushNamed(RouteNames.purchaseEntryCreate),
                    )
                  else ...[
                    Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var index = 0;
                              index < success.items.length;
                              index++) ...[
                            PurchaseEntryCardTile(
                              entry: success.items[index],
                              index: index,
                              onTap: () => showPurchaseEntryDetailScreen(
                                context,
                                success.items[index].id,
                                initialEntry: success.items[index],
                              ),
                            ),
                            if (index < success.items.length - 1)
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: Color(0xFFE2E8F0),
                              ),
                          ],
                        ],
                      ),
                    ),
                    if (success.hasMore)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: TextButton.icon(
                            onPressed: success.isLoadingMore
                                ? null
                                : () => context
                                    .read<ReadPurchaseEntriesCubit>()
                                    .loadMore(),
                            icon: const Icon(
                              Icons.expand_more_rounded,
                              size: 18,
                            ),
                            label: Text(
                              success.isLoadingMore
                                  ? 'Cargando más...'
                                  : 'Cargar más registros',
                            ),
                          ),
                        ),
                      ),
                    if (success.loadMoreError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 16,
                              color: AppThemeTokens.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                success.loadMoreError!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppThemeTokens.danger,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => context
                                  .read<ReadPurchaseEntriesCubit>()
                                  .loadMore(),
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MobileFilters extends StatefulWidget {
  const _MobileFilters();

  @override
  State<_MobileFilters> createState() => _MobileFiltersState();
}

class _MobileFiltersState extends State<_MobileFilters> {
  late final TextEditingController _docNumberController;
  late final TextEditingController _supplierDocNumberController;
  DateTime? _startDate;
  DateTime? _endDate;
  String _status = 'all';
  String _paymentType = 'all';
  SupplierInDb? _selectedSupplier;
  bool _expanded = false;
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
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: AppThemeTokens.borderRadiusSm,
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.filter_alt_outlined,
                      size: 18,
                      color: AppThemeTokens.indigo,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Filtros',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  ],
                ),
              ),
            ),
            if (_expanded) ...[
              const SizedBox(height: 4),
              DatePickerListTile(
                key: ValueKey(
                  'start_${_startDate?.millisecondsSinceEpoch}_$_clearGeneration',
                ),
                defaultDate: _startDate,
                title: 'Fecha inicio',
                onSelected: (value) => setState(() => _startDate = value),
              ),
              DatePickerListTile(
                key: ValueKey(
                  'end_${_endDate?.millisecondsSinceEpoch}_$_clearGeneration',
                ),
                defaultDate: _endDate,
                title: 'Fecha fin',
                onSelected: (value) => setState(() => _endDate = value),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: ValueKey('status_${_status}_$_clearGeneration'),
                initialValue: _status,
                isDense: true,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Estado',
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('Todos')),
                  DropdownMenuItem(value: 'pending', child: Text('Pendiente')),
                  DropdownMenuItem(value: 'approved', child: Text('Aprobada')),
                  DropdownMenuItem(value: 'cancelled', child: Text('Cancelada')),
                ],
                onChanged: (value) =>
                    setState(() => _status = value ?? 'all'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey('payment_${_paymentType}_$_clearGeneration'),
                initialValue: _paymentType,
                isDense: true,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Tipo de pago',
                  border: OutlineInputBorder(),
                  isDense: true,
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
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _selectSupplier,
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: Text(
                  _selectedSupplier?.name ?? 'Seleccionar proveedor',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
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
              const SizedBox(height: 8),
              TextField(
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SecondaryMenuButton(
                      onPressed: _clearFilters,
                      icon: const Icon(
                        Icons.cleaning_services_outlined,
                        size: 18,
                      ),
                      label: const Text('Limpiar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PrimaryMenuButton(
                      onPressed: _applyFilters,
                      icon: const Icon(Icons.filter_alt_rounded, size: 18),
                      label: const Text('Filtrar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ListBottomAppBar extends StatelessWidget {
  const _ListBottomAppBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadPurchaseEntriesCubit, ReadPurchaseEntriesState>(
      builder: (context, state) {
        final success =
            state is ReadPurchaseEntriesSuccess ? state : null;
        if (success == null || success.items.isEmpty) {
          return const SizedBox.shrink();
        }

        final pageTotal =
            success.items.fold<int>(0, (sum, entry) => sum + entry.total);

        return BottomAppBar(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Compras mostradas: ${success.items.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Total página: ${NumberFormatter.convertToMoneyLike(pageTotal)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
