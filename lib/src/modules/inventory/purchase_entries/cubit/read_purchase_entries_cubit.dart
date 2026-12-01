import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_purchase_entries_state.dart';

/// Cubit de lectura del listado de entradas por compra.
///
/// Es dueño de los filtros, del offset y de la lista visible. Escucha el
/// [ReactiveRepository.eventStream] para reflejar altas, aprobaciones,
/// cancelaciones y bajas sin refetch.
class ReadPurchaseEntriesCubit extends Cubit<ReadPurchaseEntriesState> {
  ReadPurchaseEntriesCubit({
    required this.repository,
    required this.branchId,
  }) : super(ReadPurchaseEntriesInitial()) {
    final today = DateTimeTool.getTodayMidnight();
    startDate = today.subtract(const Duration(days: 29));
    endDate = today;
    _subscription = repository.eventStream.listen(_handleRepoEvent);
  }

  static const int pageSize = 50;

  final PurchaseEntriesRepository repository;
  final String branchId;

  StreamSubscription<RepoEvent<PurchaseEntryInDb>>? _subscription;

  DateTime? startDate;
  DateTime? endDate;
  String? status;
  String? paymentType;
  String? supplierId;
  String? docNumber;
  String? supplierDocNumber;

  int _offset = 0;
  bool _isLastPage = false;
  int _generation = 0;

  bool get isLastPage => _isLastPage;

  PurchaseEntryQueryParams _buildParams({int? offset}) {
    return PurchaseEntryQueryParams(
      offset: offset ?? _offset,
      limit: pageSize,
      branchId: branchId,
      supplierId: supplierId,
      docNumber: docNumber,
      supplierDocNumber: supplierDocNumber,
      paymentType: paymentType,
      status: status,
      startDate: startDate?.millisecondsSinceEpoch,
      endDate: endDate?.endOfDay().millisecondsSinceEpoch,
    );
  }

  Future<void> loadFirstPage() async {
    final currentState = state;
    if (currentState is ReadPurchaseEntriesSuccess) {
      emit(
        currentState.copyWith(
          isRefreshing: true,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } else {
      emit(ReadPurchaseEntriesLoading());
    }

    _offset = 0;
    _isLastPage = false;
    final generation = ++_generation;

    try {
      final results = await repository.getPurchaseEntries(_buildParams(offset: 0));
      if (isClosed || generation != _generation) return;

      _offset = results.length;
      _isLastPage = results.length < pageSize;

      emit(
        ReadPurchaseEntriesSuccess(
          items: results,
          hasMore: !_isLastPage,
        ),
      );
    } catch (error) {
      if (isClosed || generation != _generation) return;
      emit(ReadPurchaseEntriesError(mapPurchaseEntryErrorMessage(error)));
    }
  }

  Future<void> refresh() => loadFirstPage();

  Future<void> applyFilters({
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    String? paymentType,
    String? supplierId,
    String? docNumber,
    String? supplierDocNumber,
  }) {
    this.startDate = startDate;
    this.endDate = endDate;
    this.status = status;
    this.paymentType = paymentType;
    this.supplierId = supplierId;
    this.docNumber = docNumber;
    this.supplierDocNumber = supplierDocNumber;
    return loadFirstPage();
  }

  Future<void> clearFilters() {
    final today = DateTimeTool.getTodayMidnight();
    return applyFilters(
      startDate: today.subtract(const Duration(days: 29)),
      endDate: today,
      status: null,
      paymentType: null,
      supplierId: null,
      docNumber: null,
      supplierDocNumber: null,
    );
  }

  Future<void> loadMore() async {
    final currentState = state;
    if (currentState is! ReadPurchaseEntriesSuccess) return;
    if (currentState.isLoadingMore ||
        currentState.isRefreshing ||
        !currentState.hasMore) {
      return;
    }

    emit(currentState.copyWith(isLoadingMore: true, clearLoadMoreError: true));
    final generation = _generation;

    try {
      final results = await repository.getPurchaseEntries(_buildParams());
      if (isClosed || generation != _generation) return;

      final latestState = state;
      if (latestState is! ReadPurchaseEntriesSuccess) return;

      final existingIds = latestState.items.map((entry) => entry.id).toSet();
      final uniqueResults = results
          .where((entry) => !existingIds.contains(entry.id))
          .toList(growable: false);

      _offset += results.length;
      _isLastPage = results.length < pageSize;

      emit(
        latestState.copyWith(
          items: [...latestState.items, ...uniqueResults],
          hasMore: !_isLastPage,
          isLoadingMore: false,
          clearLoadMoreError: true,
        ),
      );
    } catch (error) {
      if (isClosed || generation != _generation) return;
      final latestState = state;
      if (latestState is! ReadPurchaseEntriesSuccess) return;
      emit(
        latestState.copyWith(
          isLoadingMore: false,
          loadMoreError: mapPurchaseEntryErrorMessage(error),
        ),
      );
    }
  }

  void _handleRepoEvent(RepoEvent<PurchaseEntryInDb> event) {
    switch (event) {
      case RepoItemCreated(:final item):
        _markCreated(item);
      case RepoItemUpdated(:final item):
        _markUpdated(item);
      case RepoItemDeleted(:final item):
        _markDeleted(item);
    }
  }

  void _markCreated(PurchaseEntryInDb item) {
    final currentState = state;
    if (currentState is! ReadPurchaseEntriesSuccess) return;
    final summary = PurchaseEntrySummaryInDb.fromPurchaseEntry(item);
    if (!_matchesFilters(summary)) return;

    final alreadyPresent =
        currentState.items.any((entry) => entry.id == summary.id);
    if (alreadyPresent) {
      _markUpdated(item);
      return;
    }

    _offset += 1;
    emit(
      currentState.copyWith(items: [summary, ...currentState.items]),
    );
  }

  void _markUpdated(PurchaseEntryInDb item) {
    final currentState = state;
    if (currentState is! ReadPurchaseEntriesSuccess) return;
    final summary = PurchaseEntrySummaryInDb.fromPurchaseEntry(item);
    final index =
        currentState.items.indexWhere((entry) => entry.id == summary.id);
    final matches = _matchesFilters(summary);

    if (index == -1) {
      if (!matches) return;
      _offset += 1;
      emit(currentState.copyWith(items: [summary, ...currentState.items]));
      return;
    }

    if (!matches) {
      _offset = (_offset - 1).clamp(0, 1 << 30);
      emit(
        currentState.copyWith(
          items: currentState.items
              .where((entry) => entry.id != summary.id)
              .toList(growable: false),
        ),
      );
      return;
    }

    final updatedItems = List<PurchaseEntrySummaryInDb>.of(currentState.items);
    updatedItems[index] = summary;
    emit(currentState.copyWith(items: updatedItems));
  }

  void _markDeleted(PurchaseEntryInDb item) {
    final currentState = state;
    if (currentState is! ReadPurchaseEntriesSuccess) return;

    final wasVisible = currentState.items.any((entry) => entry.id == item.id);
    if (!wasVisible) return;

    _offset = (_offset - 1).clamp(0, 1 << 30);
    emit(
      currentState.copyWith(
        items: currentState.items
            .where((entry) => entry.id != item.id)
            .toList(growable: false),
      ),
    );
  }

  bool _matchesFilters(PurchaseEntrySummaryInDb item) {
    if (item.branchId != branchId) return false;
    if (status != null && item.status.name != status) return false;
    if (paymentType != null && item.paymentType.name != paymentType) {
      return false;
    }
    if (supplierId != null && item.supplierId != supplierId) return false;

    final docQuery = docNumber?.trim().toLowerCase();
    if (docQuery != null &&
        docQuery.isNotEmpty &&
        !item.docNumber.toLowerCase().contains(docQuery)) {
      return false;
    }

    final supplierDocQuery = supplierDocNumber?.trim().toLowerCase();
    if (supplierDocQuery != null &&
        supplierDocQuery.isNotEmpty &&
        !item.supplierDocNumber.toLowerCase().contains(supplierDocQuery)) {
      return false;
    }

    final start = startDate;
    if (start != null && item.docDate < start.millisecondsSinceEpoch) {
      return false;
    }

    final end = endDate;
    if (end != null && item.docDate > end.endOfDay().millisecondsSinceEpoch) {
      return false;
    }

    return true;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}

/// Traduce los códigos de error del backend de compras a mensajes legibles.
String mapPurchaseEntryErrorMessage(Object error) {
  final raw =
      error.toString().replaceFirst('HttpServiceException: ', '').trim();

  if (raw.contains('PURCHASE_ENTRIES_DISABLED')) {
    return 'El módulo de Entradas por Compra está desactivado en la configuración.';
  }
  if (raw.contains('BONUS_NOT_ALLOWED')) {
    return 'La bonificación está desactivada en la configuración de compras.';
  }
  if (raw.contains('INVOICE_DISCOUNT_NOT_ALLOWED')) {
    return 'El descuento de factura está desactivado en la configuración de compras.';
  }
  if (raw.contains('ADDITIONAL_DISCOUNT_NOT_ALLOWED')) {
    return 'El descuento adicional / pronto pago está desactivado en la configuración de compras.';
  }
  if (raw.contains('SALE_PRICE_UPDATE_NOT_ALLOWED')) {
    return 'La actualización de precio de venta está desactivada en la configuración de compras.';
  }
  if (raw.contains('DOCUMENT_EXISTS')) {
    return 'Ya existe una compra o entrada con ese número de factura del proveedor.';
  }
  if (raw.contains('DUPLICATE_PRODUCT_IN_PURCHASE')) {
    return 'La compra contiene el mismo producto más de una vez. Edita la línea existente.';
  }
  if (raw.contains('ONLY_PENDING_PURCHASE_ENTRIES_CAN_BE_EDITED')) {
    return 'Solo las compras pendientes pueden editarse.';
  }
  if (raw.contains('ONLY_PENDING_PURCHASE_ENTRIES_CAN_BE_DELETED')) {
    return 'Solo las compras pendientes pueden eliminarse.';
  }
  if (raw.contains('ONLY_PENDING_PURCHASE_ENTRIES_CAN_BE_CANCELLED')) {
    return 'Solo las compras pendientes pueden cancelarse.';
  }
  if (raw.contains('ONLY_PENDING_PURCHASE_ENTRIES_CAN_BE_APPROVED')) {
    return 'Solo las compras pendientes pueden aprobarse.';
  }
  if (raw.contains('PURCHASE_ENTRY_ALREADY_PROCESSED')) {
    return 'La compra ya fue procesada por otro usuario. Recarga e intenta de nuevo.';
  }
  if (raw.contains('PURCHASE_ENTRY_NOT_FOUND')) {
    return 'La compra ya no existe.';
  }
  if (raw.contains('SUPPLIER_NOT_FOUND')) {
    return 'El proveedor seleccionado no existe o está inactivo.';
  }
  if (raw.contains('INVALID_CONVERSION_FACTOR')) {
    return 'La unidad seleccionada no es válida para el producto.';
  }
  if (raw.contains('PRODUCT_NOT_FOUND')) {
    return 'Uno de los productos ya no está disponible para inventario.';
  }
  if (raw.contains('PURCHASE_TOTAL_MUST_BE_POSITIVE_FOR_EXPENSE')) {
    return 'No se puede registrar en Gastos/CxP una compra con total 0.';
  }
  if (raw.contains('BRANCH_NOT_FOUND')) {
    return 'La sucursal activa no es válida.';
  }

  return raw.isEmpty
      ? 'Ocurrió un error inesperado. Intenta nuevamente.'
      : raw;
}
