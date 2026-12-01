import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/quotation_order_search/cubit/read_quotation_order_search_cubit.dart';
import 'package:kardex_business/kardex_business.dart';

class _FakeOrdersDataSource implements OrdersDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CapturingOrdersRepository extends OrdersRepository {
  _CapturingOrdersRepository() : super(_FakeOrdersDataSource());

  OrderQueryParams? lastParams;
  List<OrderInDb> nextOrders = [];

  @override
  Future<ListResponse<OrderInDb>> getPaginatedOrders({
    required OrderQueryParams queryParams,
  }) async {
    lastParams = queryParams;
    return ListResponse(count: nextOrders.length, data: nextOrders);
  }
}

OrderInDb _sampleOrder({
  String id = 'o1',
  OrderStatus status = OrderStatus.draft,
  DateTime? createdAt,
}) {
  return OrderInDb(
    id: id,
    createdAt: createdAt ?? DateTime.now(),
    branchId: 'b1',
    clientId: 'c1',
    clientInfo: ClientInfo(name: 'Cliente', group: ''),
    saleItems: [],
    status: status,
    paymentType: PaymentType.cash,
    totalCost: 0,
    total: 1000,
    createdBy: const UserInfo(id: 'u1', name: 'Vendedor'),
  );
}

void main() {
  group('OrderQueryParams.onlyPending', () {
    test('serializa onlyPending solo cuando es true', () {
      expect(
        OrderQueryParams(onlyPending: true).toQueryParameters()['onlyPending'],
        'true',
      );
      expect(
        OrderQueryParams(onlyPending: false).toQueryParameters().containsKey('onlyPending'),
        isFalse,
      );
      expect(
        OrderQueryParams().toQueryParameters().containsKey('onlyPending'),
        isFalse,
      );
    });
  });

  group('ReadQuotationOrderSearchCubit', () {
    test('inicia con rango de 1 mes (30 días) y filtro pendientes por defecto', () async {
      final repo = _CapturingOrdersRepository();
      final cubit = ReadQuotationOrderSearchCubit(ordersRepository: repo);
      addTearDown(cubit.close);

      final today = DateTimeTool.getTodayMidnight();
      expect(cubit.endDate, today);
      expect(cubit.startDate, today.subtract(const Duration(days: 29)));
      expect(cubit.statusFilter, QuotationOrderStatusFilter.pending);

      await cubit.loadDocuments('b1');
      expect(repo.lastParams?.onlyPending, isTrue);
      expect(repo.lastParams?.status, isNull);
    });

    test('mapea completadas, canceladas y todas en _buildParams y restaura en clearFilters', () async {
      final repo = _CapturingOrdersRepository();
      final cubit = ReadQuotationOrderSearchCubit(ordersRepository: repo);
      addTearDown(cubit.close);

      cubit.statusFilter = QuotationOrderStatusFilter.completed;
      await cubit.loadDocuments('b1');
      expect(repo.lastParams?.status, OrderStatus.completed);
      expect(repo.lastParams?.onlyPending, isNull);

      cubit.statusFilter = QuotationOrderStatusFilter.cancelled;
      await cubit.loadDocuments('b1');
      expect(repo.lastParams?.status, OrderStatus.cancelled);
      expect(repo.lastParams?.onlyPending, isNull);

      cubit.statusFilter = QuotationOrderStatusFilter.all;
      await cubit.loadDocuments('b1');
      expect(repo.lastParams?.status, isNull);
      expect(repo.lastParams?.onlyPending, isNull);

      cubit.clearFilters('b1');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.statusFilter, QuotationOrderStatusFilter.pending);
      expect(repo.lastParams?.onlyPending, isTrue);
    });

    test('remueve cotización de la lista en pendientes cuando pasa a completada', () async {
      final repo = _CapturingOrdersRepository();
      final draft = _sampleOrder(id: 'o1', status: OrderStatus.draft);
      repo.nextOrders = [draft];

      final cubit = ReadQuotationOrderSearchCubit(ordersRepository: repo);
      addTearDown(cubit.close);

      await cubit.loadDocuments('b1');
      expect((cubit.state as ReadQuotationOrderSearchSuccess).orders, hasLength(1));

      repo.notifyItemUpdated(_sampleOrder(id: 'o1', status: OrderStatus.completed));
      await Future<void>.delayed(Duration.zero);

      expect((cubit.state as ReadQuotationOrderSearchSuccess).orders, isEmpty);
    });
  });
}
