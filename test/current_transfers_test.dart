import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/cubits/transfers/read_transfers_cubit.dart';
import 'package:kardex_app_front/src/modules/inventory/current_tranfers/widget/transfer_direction_badge.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeTransfersDataSource implements TransfersDataSource {
  Map<String, String>? lastQueryParams;
  List<Map<String, dynamic>> itemsToReturn = [];
  Future<Map<String, dynamic>> Function(Map<String, String>)? onGetAll;

  @override
  Future<Map<String, dynamic>> getAllTransfers(Map<String, String> queryParams) async {
    lastQueryParams = Map<String, String>.from(queryParams);
    if (onGetAll != null) {
      return onGetAll!(queryParams);
    }
    return {
      'count': itemsToReturn.length,
      'data': itemsToReturn,
    };
  }

  @override
  Future<Map<String, dynamic>> createTransfer(Map<String, dynamic> transfer) async => {
        'id': 'tr-new',
        'createdAt': 1700000000000,
        'origin': transfer['origin'],
        'originName': transfer['originName'],
        'destination': transfer['destination'],
        'destinationName': transfer['destinationName'],
        'docNumber': 'TR-999',
        'description': '',
        'status': 'inTransit',
        'items': <Map<String, dynamic>>[],
        'createdBy': {'id': 'u1', 'name': 'Admin'},
      };

  @override
  Future<Map<String, dynamic>> receiveTransfer(String id, Map<String, dynamic> intent) async => {
        'id': id,
        'createdAt': 1700000000000,
        'origin': 'b2',
        'originName': 'Sucursal B',
        'destination': 'b1',
        'destinationName': 'Sucursal A',
        'docNumber': 'TR-001',
        'description': '',
        'status': 'received',
        'items': <Map<String, dynamic>>[],
        'createdBy': {'id': 'u1', 'name': 'Admin'},
      };

  @override
  Future<Map<String, dynamic>> cancelTransfer(String id, Map<String, dynamic> intent) async => {
        'id': id,
        'createdAt': 1700000000000,
        'origin': 'b1',
        'originName': 'Sucursal A',
        'destination': 'b2',
        'destinationName': 'Sucursal B',
        'docNumber': 'TR-002',
        'description': '',
        'status': 'cancelled',
        'items': <Map<String, dynamic>>[],
        'createdBy': {'id': 'u1', 'name': 'Admin'},
      };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransferInDb _sampleTransfer({
  String id = 'tr-1',
  String origin = 'b1',
  String destination = 'b2',
  TransferStatus status = TransferStatus.inTransit,
  String docNumber = 'TR-001',
}) {
  return TransferInDb(
    id: id,
    createdAt: 1700000000000,
    origin: origin,
    originName: 'Sucursal $origin',
    destination: destination,
    destinationName: 'Sucursal $destination',
    docNumber: docNumber,
    status: status,
    items: const [],
    createdBy: const UserInfo(id: 'u1', name: 'Admin'),
  );
}

Map<String, dynamic> _sampleJson({
  String id = 'tr-1',
  String origin = 'b1',
  String destination = 'b2',
  String status = 'inTransit',
}) {
  return {
    'id': id,
    'createdAt': 1700000000000,
    'origin': origin,
    'originName': 'Sucursal $origin',
    'destination': destination,
    'destinationName': 'Sucursal $destination',
    'docNumber': 'TR-001',
    'description': '',
    'status': status,
    'items': <Map<String, dynamic>>[],
    'createdBy': {'id': 'u1', 'name': 'Admin'},
  };
}

void main() {
  group('TransfersRepository reactivo', () {
    test('emite eventos al crear, recibir y cancelar transferencias', () async {
      final ds = _FakeTransfersDataSource();
      final repo = TransfersRepository(ds);
      final events = <RepoEvent<TransferInDb>>[];
      final sub = repo.eventStream.listen(events.add);

      await repo.createTransfer(
        CreateTransfer(
          origin: 'b1',
          originName: 'Sucursal A',
          destination: 'b2',
          destinationName: 'Sucursal B',
          status: TransferStatus.inTransit,
          items: const [],
          createdBy: const UserInfo(id: 'u1', name: 'Admin'),
        ),
      );
      await repo.receiveTransfer(
        'tr-1',
        ReceiveTransferIntent(
          receivedAt: 1700000001000,
          receivedBy: const UserInfo(id: 'u2', name: 'Receptor'),
        ),
      );
      await repo.cancelTransfer(
        'tr-2',
        CancelTransferIntent(
          cancelledAt: 1700000002000,
          cancelledBy: const UserInfo(id: 'u1', name: 'Admin'),
        ),
      );

      await Future<void>.delayed(Duration.zero);

      expect(events.length, 3);
      expect(events[0], isA<RepoItemCreated<TransferInDb>>());
      expect(events[1], isA<RepoItemUpdated<TransferInDb>>());
      expect(events[2], isA<RepoItemUpdated<TransferInDb>>());

      await sub.cancel();
    });
  });

  group('ReadTransfersCubit', () {
    test('carga inicial con TransferFilterType.all usa branchId y soporta filtros y clearFilters', () async {
      final ds = _FakeTransfersDataSource()
        ..itemsToReturn = [_sampleJson(id: 'tr-1', origin: 'b1', destination: 'b2')];
      final repo = TransfersRepository(ds);
      final cubit = ReadTransfersCubit(transfersRepository: repo);

      await cubit.loadPaginatedTransfers('b1');
      expect(cubit.currentFilterType, TransferFilterType.all);
      expect(cubit.statusFilter, isNull);
      expect(ds.lastQueryParams?['branchId'], 'b1');
      expect(ds.lastQueryParams?.containsKey('origin'), isFalse);
      expect(ds.lastQueryParams?.containsKey('destination'), isFalse);
      expect(cubit.state, isA<ReadTransfersSuccess>());

      cubit.setFilterType(TransferFilterType.sent, 'b1');
      await Future<void>.delayed(Duration.zero);
      expect(ds.lastQueryParams?['origin'], 'b1');
      expect(ds.lastQueryParams?.containsKey('branchId'), isFalse);

      cubit.setStatusFilter(TransferStatus.inTransit, 'b1');
      await Future<void>.delayed(Duration.zero);
      expect(ds.lastQueryParams?['status'], 'inTransit');
      expect(ds.lastQueryParams?['origin'], 'b1');

      cubit.clearFilters('b1');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.currentFilterType, TransferFilterType.all);
      expect(cubit.statusFilter, isNull);
      expect(ds.lastQueryParams?['branchId'], 'b1');
      expect(ds.lastQueryParams?.containsKey('status'), isFalse);

      await cubit.close();
    });

    test('actualiza lista reactivamente cuando el repositorio emite created/updated', () async {
      final ds = _FakeTransfersDataSource()
        ..itemsToReturn = [_sampleJson(id: 'tr-1', origin: 'b1', destination: 'b2')];
      final repo = TransfersRepository(ds);
      final cubit = ReadTransfersCubit(transfersRepository: repo);

      await cubit.loadPaginatedTransfers('b1');

      // Crear una transferencia donde participa b1
      final created = _sampleTransfer(id: 'tr-new', origin: 'b2', destination: 'b1');
      repo.notifyItemCreated(created);
      await Future<void>.delayed(Duration.zero);

      var state = cubit.state as ReadTransfersSuccess;
      expect(state.transfers.map((e) => e.id), contains('tr-new'));
      expect(state.newTransferIds, contains('tr-new'));

      // Filtrar solo inTransit y actualizar tr-new a received -> debe removerse
      cubit.setStatusFilter(TransferStatus.inTransit, 'b1');
      await Future<void>.delayed(Duration.zero);
      repo.notifyItemUpdated(
        _sampleTransfer(
          id: 'tr-1',
          origin: 'b1',
          destination: 'b2',
          status: TransferStatus.received,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      state = cubit.state as ReadTransfersSuccess;
      expect(state.transfers.any((e) => e.id == 'tr-1'), isFalse);

      await cubit.close();
    });

    test('soporta TransferFilterType.received, RepoItemUpdated in-place y RepoItemDeleted', () async {
      final ds = _FakeTransfersDataSource()
        ..itemsToReturn = [_sampleJson(id: 'tr-1', origin: 'b2', destination: 'b1')];
      final repo = TransfersRepository(ds);
      final cubit = ReadTransfersCubit(transfersRepository: repo);

      cubit.setFilterType(TransferFilterType.received, 'b1');
      await Future<void>.delayed(Duration.zero);
      expect(ds.lastQueryParams?['destination'], 'b1');
      expect(ds.lastQueryParams?.containsKey('origin'), isFalse);

      // Crear uno que sale de b1 (no debe entrar en received)
      repo.notifyItemCreated(_sampleTransfer(id: 'tr-out', origin: 'b1', destination: 'b2'));
      await Future<void>.delayed(Duration.zero);
      var state = cubit.state as ReadTransfersSuccess;
      expect(state.transfers.any((e) => e.id == 'tr-out'), isFalse);

      // Actualizar tr-1 in-place
      repo.notifyItemUpdated(
        _sampleTransfer(
          id: 'tr-1',
          origin: 'b2',
          destination: 'b1',
          status: TransferStatus.received,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      state = cubit.state as ReadTransfersSuccess;
      expect(state.transfers.first.status, TransferStatus.received);
      expect(state.updatedTransferIds, contains('tr-1'));

      // Eliminar tr-1
      repo.notifyItemDeleted(_sampleTransfer(id: 'tr-1', origin: 'b2', destination: 'b1'));
      await Future<void>.delayed(Duration.zero);
      state = cubit.state as ReadTransfersSuccess;
      expect(state.transfers, isEmpty);

      await cubit.close();
    });

    test('emite ReadTransfersError cuando falla la carga inicial', () async {
      final ds = _FakeTransfersDataSource()
        ..onGetAll = (_) async => throw Exception('Error de red');
      final repo = TransfersRepository(ds);
      final cubit = ReadTransfersCubit(transfersRepository: repo);

      await cubit.loadPaginatedTransfers('b1');
      expect(cubit.state, isA<ReadTransfersError>());
      expect((cubit.state as ReadTransfersError).message, contains('Error de red'));

      await cubit.close();
    });

    test('descarta respuestas obsoletas ante cambios rápidos de filtro', () async {
      final firstCompleter = Completer<Map<String, dynamic>>();
      final secondCompleter = Completer<Map<String, dynamic>>();
      var callCount = 0;

      final ds = _FakeTransfersDataSource()
        ..onGetAll = (_) {
          callCount++;
          return callCount == 1 ? firstCompleter.future : secondCompleter.future;
        };
      final repo = TransfersRepository(ds);
      final cubit = ReadTransfersCubit(transfersRepository: repo);

      // Dispara petición 1 (sent) y sin esperar dispara petición 2 (received)
      final f1 = cubit.loadPaginatedTransfers('b1');
      cubit.setFilterType(TransferFilterType.received, 'b1');

      // Completa primero la petición 2
      secondCompleter.complete({
        'count': 1,
        'data': [_sampleJson(id: 'tr-received', origin: 'b2', destination: 'b1')],
      });
      await Future<void>.delayed(Duration.zero);

      // Completa tarde la petición 1 (obsoleta)
      firstCompleter.complete({
        'count': 1,
        'data': [_sampleJson(id: 'tr-stale', origin: 'b1', destination: 'b2')],
      });
      await f1;

      final state = cubit.state as ReadTransfersSuccess;
      expect(state.transfers.map((e) => e.id).toList(), ['tr-received']);

      await cubit.close();
    });

    test('getNextPage evita concurrencia, deduplica y maneja errores de paginación', () async {
      final page1 = List.generate(
        50,
        (i) => _sampleJson(id: 'tr-$i', origin: 'b1', destination: 'b2'),
      );
      final page2Completer = Completer<Map<String, dynamic>>();
      var calls = 0;

      final ds = _FakeTransfersDataSource()
        ..onGetAll = (params) {
          calls++;
          if (calls == 1) {
            return Future.value({'count': 50, 'data': page1});
          }
          if (calls == 2) {
            return page2Completer.future;
          }
          return Future<Map<String, dynamic>>.error(Exception('Fallo pagina 3'));
        };

      final repo = TransfersRepository(ds);
      final cubit = ReadTransfersCubit(transfersRepository: repo);

      await cubit.loadPaginatedTransfers('b1');
      expect(cubit.isLastPage, isFalse);

      // Dos llamadas concurrentes -> solo debe disparar una petición HTTP (calls == 2)
      final p2 = cubit.getNextPage('b1');
      final p2Dup = cubit.getNextPage('b1');
      expect(calls, 2);
      expect((cubit.state as ReadTransfersSuccess).isLoadingMore, isTrue);

      page2Completer.complete({
        'count': 50,
        'data': [
          _sampleJson(id: 'tr-49', origin: 'b1', destination: 'b2'), // duplicado
          ...List.generate(49, (i) => _sampleJson(id: 'tr-${50 + i}', origin: 'b1', destination: 'b2')),
        ],
      });
      await Future.wait([p2, p2Dup]);

      var state = cubit.state as ReadTransfersSuccess;
      expect(state.isLoadingMore, isFalse);
      expect(state.transfers.length, 99);
      expect(cubit.isLastPage, isFalse);

      // Tercera página falla -> expone loadMoreError
      await cubit.getNextPage('b1');
      state = cubit.state as ReadTransfersSuccess;
      expect(state.isLoadingMore, isFalse);
      expect(state.loadMoreError, contains('Fallo pagina 3'));

      await cubit.close();
    });
  });

  group('TransferDirectionBadge', () {
    testWidgets('muestra flecha saliente para Enviado y entrante para Recibido', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TransferDirectionBadge(isOutgoing: true),
                TransferDirectionBadge(isOutgoing: false),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Enviado'), findsOneWidget);
      expect(find.text('Recibido'), findsOneWidget);
      expect(find.byIcon(Icons.call_made_rounded), findsOneWidget);
      expect(find.byIcon(Icons.call_received_rounded), findsOneWidget);
    });
  });
}
