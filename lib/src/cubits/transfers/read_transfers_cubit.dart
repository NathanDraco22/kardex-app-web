import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';

part 'read_transfers_state.dart';

enum TransferFilterType {
  all('Todos'),
  sent('Enviados'),
  received('Recibidos');

  const TransferFilterType(this.label);
  final String label;
}

class ReadTransfersCubit extends Cubit<ReadTransfersState> {
  ReadTransfersCubit({required this.transfersRepository}) : super(ReadTransfersInitial()) {
    _subscription = transfersRepository.eventStream.listen(_handleRepoEvent);
  }

  final TransfersRepository transfersRepository;

  StreamSubscription<RepoEvent<TransferInDb>>? _subscription;

  List<TransferInDb> _cache = [];
  final Set<String> _newTransferIds = {};
  final Set<String> _updatedTransferIds = {};
  bool isLastPage = false;
  int _requestSeq = 0;
  bool _isLoadingMore = false;
  String? _loadMoreError;

  String? _branchId;
  TransferFilterType _currentFilterType = TransferFilterType.all;
  TransferStatus? _statusFilter;

  TransferQueryParams _buildParams(String branchId, {int offset = 0}) {
    String? origin;
    String? destination;
    String? queryBranchId;

    switch (_currentFilterType) {
      case TransferFilterType.all:
        queryBranchId = branchId;
      case TransferFilterType.sent:
        origin = branchId;
      case TransferFilterType.received:
        destination = branchId;
    }

    return TransferQueryParams(
      offset: offset,
      limit: 50,
      status: _statusFilter?.toJson(),
      origin: origin,
      destination: destination,
      branchId: queryBranchId,
    );
  }

  Future<void> loadPaginatedTransfers(String branchId) async {
    final requestId = ++_requestSeq;
    _branchId = branchId;
    _isLoadingMore = false;
    _loadMoreError = null;
    emit(ReadTransfersLoading());
    try {
      _cache = [];
      _newTransferIds.clear();
      _updatedTransferIds.clear();
      isLastPage = false;

      final params = _buildParams(branchId, offset: 0);
      final response = await transfersRepository.getAllTransfers(params);

      if (isClosed || requestId != _requestSeq) return;

      _cache = List<TransferInDb>.from(response);
      if (response.length < 50) {
        isLastPage = true;
      }

      emit(_buildSuccessState());
    } catch (e) {
      if (isClosed || requestId != _requestSeq) return;

      emit(ReadTransfersError(e.toString()));
    }
  }

  Future<void> getNextPage(String branchId) async {
    if (isLastPage || _isLoadingMore || state is! ReadTransfersSuccess) return;
    final requestId = _requestSeq;
    _branchId = branchId;
    _isLoadingMore = true;
    _loadMoreError = null;
    emit(_buildSuccessState());

    try {
      final params = _buildParams(branchId, offset: _cache.length);
      final response = await transfersRepository.getAllTransfers(params);

      if (isClosed || requestId != _requestSeq) return;

      final existingIds = _cache.map((e) => e.id).toSet();
      final nextItems = response.where((item) => !existingIds.contains(item.id));
      _cache = [..._cache, ...nextItems];

      if (response.length < 50) {
        isLastPage = true;
      }
      _isLoadingMore = false;
      emit(_buildSuccessState());
    } catch (e) {
      if (isClosed || requestId != _requestSeq) return;
      _isLoadingMore = false;
      _loadMoreError = e.toString();
      emit(_buildSuccessState());
    }
  }

  void setFilterType(TransferFilterType type, String branchId) {
    if (_currentFilterType == type) return;
    _currentFilterType = type;
    loadPaginatedTransfers(branchId);
  }

  void setStatusFilter(TransferStatus? status, String branchId) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    loadPaginatedTransfers(branchId);
  }

  void clearFilters(String branchId) {
    if (_currentFilterType == TransferFilterType.all && _statusFilter == null) {
      return;
    }
    _currentFilterType = TransferFilterType.all;
    _statusFilter = null;
    loadPaginatedTransfers(branchId);
  }

  void _handleRepoEvent(RepoEvent<TransferInDb> event) {
    if (isClosed || state is! ReadTransfersSuccess) return;

    switch (event) {
      case RepoItemCreated<TransferInDb>(:final item):
        if (!_matchesFilters(item)) return;
        final exists = _cache.any((element) => element.id == item.id);
        if (exists) return;
        _cache = [item, ..._cache];
        _updatedTransferIds.remove(item.id);
        _newTransferIds.add(item.id);
        emit(_buildSuccessState());

      case RepoItemUpdated<TransferInDb>(:final item):
        final index = _cache.indexWhere((element) => element.id == item.id);
        final matches = _matchesFilters(item);

        if (!matches) {
          if (index == -1) return;
          _cache = _cache.where((e) => e.id != item.id).toList();
          _newTransferIds.remove(item.id);
          _updatedTransferIds.remove(item.id);
          emit(_buildSuccessState());
          return;
        }

        if (index == -1) {
          _cache = [item, ..._cache];
        } else {
          final updatedList = List<TransferInDb>.from(_cache);
          updatedList[index] = item;
          _cache = updatedList;
        }
        _newTransferIds.remove(item.id);
        _updatedTransferIds.add(item.id);
        emit(_buildSuccessState());

      case RepoItemDeleted<TransferInDb>(:final item):
        final exists = _cache.any((element) => element.id == item.id);
        if (!exists) return;
        _cache = _cache.where((e) => e.id != item.id).toList();
        _newTransferIds.remove(item.id);
        _updatedTransferIds.remove(item.id);
        emit(_buildSuccessState());
    }
  }

  bool _matchesFilters(TransferInDb item) {
    if (_branchId != null) {
      switch (_currentFilterType) {
        case TransferFilterType.all:
          if (item.origin != _branchId && item.destination != _branchId) {
            return false;
          }
        case TransferFilterType.sent:
          if (item.origin != _branchId) return false;
        case TransferFilterType.received:
          if (item.destination != _branchId) return false;
      }
    }
    if (_statusFilter != null && item.status != _statusFilter) return false;
    return true;
  }

  ReadTransfersSuccess _buildSuccessState() {
    return ReadTransfersSuccess(
      List<TransferInDb>.unmodifiable(_cache),
      _cache.length,
      newTransferIds: Set<String>.unmodifiable(_newTransferIds),
      updatedTransferIds: Set<String>.unmodifiable(_updatedTransferIds),
      isLoadingMore: _isLoadingMore,
      loadMoreError: _loadMoreError,
    );
  }

  TransferFilterType get currentFilterType => _currentFilterType;
  TransferStatus? get statusFilter => _statusFilter;

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
