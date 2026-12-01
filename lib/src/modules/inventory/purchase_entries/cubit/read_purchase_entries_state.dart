part of 'read_purchase_entries_cubit.dart';

sealed class ReadPurchaseEntriesState {
  const ReadPurchaseEntriesState();
}

final class ReadPurchaseEntriesInitial extends ReadPurchaseEntriesState {}

final class ReadPurchaseEntriesLoading extends ReadPurchaseEntriesState {}

class ReadPurchaseEntriesSuccess extends ReadPurchaseEntriesState {
  const ReadPurchaseEntriesSuccess({
    required this.items,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.loadMoreError,
  });

  final List<PurchaseEntrySummaryInDb> items;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isRefreshing;
  final String? loadMoreError;

  ReadPurchaseEntriesSuccess copyWith({
    List<PurchaseEntrySummaryInDb>? items,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isRefreshing,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return ReadPurchaseEntriesSuccess(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }
}

final class ReadPurchaseEntriesError extends ReadPurchaseEntriesState {
  const ReadPurchaseEntriesError(this.message);

  final String message;
}
