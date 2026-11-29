import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/cubit/read_users_arqueo_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/users_arqueo_filter_bar.dart';
import 'package:kardex_app_front/widgets/date_picker_listile.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeCompositeDataSource implements CompositeDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

typedef _CompositeHandler =
    Future<UsersCashArqueoComposite> Function({
      required String branchId,
      required DateTime startDate,
      required DateTime endDate,
      required List<String> userIds,
    });

class _FakeCompositeRepository extends CompositeRepository {
  _FakeCompositeRepository(this.handler) : super(_FakeCompositeDataSource());

  final _CompositeHandler handler;

  @override
  Future<UsersCashArqueoComposite> getUsersCashArqueo({
    required String branchId,
    required DateTime startDate,
    required DateTime endDate,
    required List<String> userIds,
  }) {
    return handler(
      branchId: branchId,
      startDate: startDate,
      endDate: endDate,
      userIds: userIds,
    );
  }
}

UserInDb _user(String id, String username) {
  return UserInDb(
    id: id,
    username: username,
    password: 'secret',
    role: 'Vendedor',
    branches: const ['branch-1'],
    createdAt: DateTime(2026, 1, 1),
  );
}

UserCashArqueoSummaryComposite _summary(
  String userId, {
  int cashInvoicesTotal = 0,
  int cashInvoicesCount = 0,
}) {
  return UserCashArqueoSummaryComposite(
    userId: userId,
    cashInvoicesTotal: cashInvoicesTotal,
    cashInvoicesCount: cashInvoicesCount,
  );
}

UsersCashArqueoComposite _composite(
  List<UserCashArqueoSummaryComposite> users,
) {
  return UsersCashArqueoComposite(branchId: 'branch-1', users: users);
}

void main() {
  group('ReadUsersArqueoCubit', () {
    test('hace una sola llamada composite para dos usuarios', () async {
      var calls = 0;
      List<String>? requestedUserIds;
      DateTime? requestedStartDate;
      DateTime? requestedEndDate;
      String? requestedBranchId;

      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) async {
          calls++;
          requestedBranchId = branchId;
          requestedStartDate = startDate;
          requestedEndDate = endDate;
          requestedUserIds = userIds;
          return _composite([
            _summary(
              'user-1',
              cashInvoicesTotal: 10_000,
              cashInvoicesCount: 1,
            ),
            _summary(
              'user-2',
              cashInvoicesTotal: 20_000,
              cashInvoicesCount: 1,
            ),
          ]);
        },
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );

      await cubit.setUsers([_user('user-1', 'Ana'), _user('user-2', 'Luis')]);
      await cubit.loadReports('branch-1');

      expect(calls, 1);
      expect(requestedBranchId, 'branch-1');
      expect(requestedStartDate, DateTime(2026, 11, 28));
      expect(requestedEndDate, DateTime(2026, 11, 29));
      expect(requestedUserIds, ['user-1', 'user-2']);

      final state = cubit.state as ReadUsersArqueoLoaded;
      expect(state.entries, hasLength(2));
      expect(state.entries[0].summary?.netCash, 10_000);
      expect(state.entries[1].summary?.netCash, 20_000);
      expect(state.entries.every((entry) => entry.result == null), isTrue);
    });

    test('usuario sin fila en el composite queda en ceros', () async {
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) async {
          return _composite([
            _summary('user-1', cashInvoicesTotal: 5_000, cashInvoicesCount: 1),
          ]);
        },
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );

      await cubit.setUsers([_user('user-1', 'Ana'), _user('user-2', 'Luis')]);
      await cubit.loadReports('branch-1');

      final entries = (cubit.state as ReadUsersArqueoLoaded).entries;
      expect(entries[0].summary?.netCash, 5_000);
      expect(entries[1].summary?.netCash, 0);
      expect(entries[1].summary?.cashInvoicesCount, 0);
    });

    test('sin usuarios seleccionados emite una lista vacía y no consulta', () async {
      var calls = 0;
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) async {
          calls++;
          return _composite(const []);
        },
      );
      final cubit = ReadUsersArqueoCubit(compositeRepository: repository);

      await cubit.loadReports('branch-1');

      final state = cubit.state as ReadUsersArqueoLoaded;
      expect(state.entries, isEmpty);
      expect(calls, 0);
    });

    test('un error global emite ReadUsersArqueoError', () async {
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) async {
          throw Exception('fallo de red');
        },
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );

      await cubit.setUsers([_user('user-1', 'Ana')]);
      await cubit.loadReports('branch-1');

      final state = cubit.state;
      expect(state, isA<ReadUsersArqueoError>());
      expect((state as ReadUsersArqueoError).message, contains('fallo de red'));
    });

    test('el reintento recarga el composite completo', () async {
      var calls = 0;
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) async {
          calls++;
          return _composite([
            _summary(
              'user-1',
              cashInvoicesTotal: calls == 1 ? 1_000 : 7_000,
              cashInvoicesCount: 1,
            ),
          ]);
        },
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );
      final user = _user('user-1', 'Ana');

      await cubit.setUsers([user]);
      await cubit.loadReports('branch-1');
      expect(
        (cubit.state as ReadUsersArqueoLoaded).entries.single.summary?.netCash,
        1_000,
      );

      await cubit.retryUser(user);

      expect(calls, 2);
      expect(
        (cubit.state as ReadUsersArqueoLoaded).entries.single.summary?.netCash,
        7_000,
      );
    });

    test('clearSelection deja el estado cargado vacío', () async {
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) async => _composite(const []),
      );
      final cubit = ReadUsersArqueoCubit(compositeRepository: repository);

      await cubit.setUsers([_user('user-1', 'Ana')]);
      cubit.clearSelection();

      final state = cubit.state as ReadUsersArqueoLoaded;
      expect(state.entries, isEmpty);
      expect(cubit.selectedUsers, isEmpty);
    });

    test('los getters del estado consolidan exitosos y errores', () {
      final loaded = ReadUsersArqueoLoaded([
        UsersArqueoEntry.success(
          user: _user('user-1', 'Ana'),
          summary: const UserCashArqueoSummary(
            cashInvoicesTotal: 1_000,
            cashInvoicesCount: 1,
          ),
        ),
        UsersArqueoEntry.success(
          user: _user('user-2', 'Luis'),
          summary: const UserCashArqueoSummary(
            cashInvoicesTotal: 2_000,
            cashInvoicesCount: 2,
          ),
        ),
        UsersArqueoEntry.failure(
          user: _user('user-3', 'Pedro'),
          error: 'fallo',
        ),
        UsersArqueoEntry.loading(_user('user-4', 'Rosa')),
      ]);

      expect(loaded.successfulEntries, hasLength(2));
      expect(loaded.successCount, 2);
      expect(loaded.errorCount, 1);
      expect(loaded.loadingCount, 1);
      expect(loaded.totalSummary?.cashInvoicesTotal, 3_000);
      expect(loaded.totalSummary?.cashInvoicesCount, 3);
      expect(loaded.totalSummary?.netCash, 3_000);

      const empty = ReadUsersArqueoLoaded([]);
      expect(empty.successCount, 0);
      expect(empty.errorCount, 0);
      expect(empty.loadingCount, 0);
      expect(empty.totalSummary, isNull);

      final onlyErrors = ReadUsersArqueoLoaded([
        UsersArqueoEntry.failure(
          user: _user('user-5', 'Elena'),
          error: 'sin red',
        ),
      ]);
      expect(onlyErrors.successCount, 0);
      expect(onlyErrors.errorCount, 1);
      expect(onlyErrors.loadingCount, 0);
      expect(onlyErrors.totalSummary, isNull);
    });

    test('bloquea cargas y acciones concurrentes mientras está cargando', () async {
      final firstLoadCompleter = Completer<UsersCashArqueoComposite>();
      var calls = 0;
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) {
          calls++;
          if (calls == 1) return firstLoadCompleter.future;
          return Future.value(
            _composite([
              _summary(
                'user-1',
                cashInvoicesTotal: 6_000,
                cashInvoicesCount: 1,
              ),
            ]),
          );
        },
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );
      final user = _user('user-1', 'Ana');

      await cubit.setUsers([user]);
      final firstLoad = cubit.loadReports('branch-1');
      await cubit.loadReports('branch-1');

      expect(calls, 1);
      expect(cubit.isBusy, isTrue);
      expect(cubit.state, isA<ReadUsersArqueoLoading>());

      await cubit.setUsers([_user('user-2', 'Luis')]);
      await cubit.setDate(DateTime(2026, 11, 29));
      cubit.clearSelection();
      await cubit.retryUser(user);

      expect(calls, 1);
      expect(cubit.selectedUsers.single.id, 'user-1');
      expect(cubit.date, DateTime(2026, 11, 28));
      expect(cubit.state, isA<ReadUsersArqueoLoading>());

      firstLoadCompleter.complete(
        _composite([
          _summary('user-1', cashInvoicesTotal: 1_000, cashInvoicesCount: 1),
        ]),
      );
      await firstLoad;
      expect(cubit.isBusy, isFalse);
      expect(cubit.state, isA<ReadUsersArqueoLoaded>());

      await cubit.loadReports('branch-1');

      expect(calls, 2);
      final state = cubit.state as ReadUsersArqueoLoaded;
      expect(state.entries.single.summary?.netCash, 6_000);
    });

    test('el reintento bloquea fecha y carga, y se libera al terminar', () async {
      final retryCompleter = Completer<UsersCashArqueoComposite>();
      var calls = 0;
      final requestedDates = <DateTime>[];
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) {
          calls++;
          requestedDates.add(startDate);
          if (calls == 1) {
            return Future.value(
              _composite([
                _summary(
                  'user-1',
                  cashInvoicesTotal: 1_000,
                  cashInvoicesCount: 1,
                ),
              ]),
            );
          }
          if (calls == 2) return retryCompleter.future;
          return Future.value(
            _composite([
              _summary(
                'user-1',
                cashInvoicesTotal: 9_000,
                cashInvoicesCount: 1,
              ),
            ]),
          );
        },
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );
      final user = _user('user-1', 'Ana');

      await cubit.setUsers([user]);
      await cubit.loadReports('branch-1');
      expect(cubit.isBusy, isFalse);

      final retry = cubit.retryUser(user);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.isBusy, isTrue);
      expect(calls, 2);

      await cubit.setDate(DateTime(2026, 11, 30));
      await cubit.loadReports('branch-1');

      expect(cubit.date, DateTime(2026, 11, 28));
      expect(calls, 2);
      expect(requestedDates.last, DateTime(2026, 11, 28));

      retryCompleter.complete(
        _composite([
          _summary('user-1', cashInvoicesTotal: 7_000, cashInvoicesCount: 1),
        ]),
      );
      await retry;

      expect(cubit.isBusy, isFalse);
      expect(
        (cubit.state as ReadUsersArqueoLoaded).entries.single.summary?.netCash,
        7_000,
      );

      await cubit.setDate(DateTime(2026, 11, 30));

      expect(calls, 3);
      expect(cubit.date, DateTime(2026, 11, 30));
      expect(requestedDates.last, DateTime(2026, 11, 30));
      expect(
        (cubit.state as ReadUsersArqueoLoaded).entries.single.summary?.netCash,
        9_000,
      );
    });

    testWidgets('deshabilita los controles del filtro mientras carga', (
      tester,
    ) async {
      final loadCompleter = Completer<UsersCashArqueoComposite>();
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) => loadCompleter.future,
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );

      await cubit.setUsers([_user('user-1', 'Ana')]);
      final load = cubit.loadReports('branch-1');

      await tester.pumpWidget(
        BlocProvider<ReadUsersArqueoCubit>.value(
          value: cubit,
          child: const MaterialApp(
            home: Scaffold(body: UsersArqueoFilterBar()),
          ),
        ),
      );

      final usersButton = tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.byIcon(Icons.groups_2_outlined),
          matching: find.byType(OutlinedButton),
        ),
      );
      final clearButton = tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.text('Limpiar'),
          matching: find.byType(OutlinedButton),
        ),
      );
      final filterButton = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Filtrar'),
          matching: find.byType(FilledButton),
        ),
      );
      final datePicker = tester.widget<DatePickerListTile>(
        find.byType(DatePickerListTile),
      );

      expect(usersButton.onPressed, isNull);
      expect(clearButton.onPressed, isNull);
      expect(filterButton.onPressed, isNull);
      expect(datePicker.isActive, isFalse);

      loadCompleter.complete(_composite(const []));
      await load;
      await tester.pump();

      final enabledUsersButton = tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.byIcon(Icons.groups_2_outlined),
          matching: find.byType(OutlinedButton),
        ),
      );
      final enabledDatePicker = tester.widget<DatePickerListTile>(
        find.byType(DatePickerListTile),
      );

      expect(enabledUsersButton.onPressed, isNotNull);
      expect(enabledDatePicker.isActive, isTrue);
    });

    testWidgets('la barra se rehabilita al terminar el reintento', (
      tester,
    ) async {
      final retryCompleter = Completer<UsersCashArqueoComposite>();
      var calls = 0;
      final repository = _FakeCompositeRepository(
        ({
          required branchId,
          required startDate,
          required endDate,
          required userIds,
        }) {
          calls++;
          if (calls == 1) {
            return Future.value(
              _composite([
                _summary(
                  'user-1',
                  cashInvoicesTotal: 1_000,
                  cashInvoicesCount: 1,
                ),
              ]),
            );
          }
          return retryCompleter.future;
        },
      );
      final cubit = ReadUsersArqueoCubit(
        compositeRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );
      final user = _user('user-1', 'Ana');

      await cubit.setUsers([user]);
      await cubit.loadReports('branch-1');

      await tester.pumpWidget(
        BlocProvider<ReadUsersArqueoCubit>.value(
          value: cubit,
          child: const MaterialApp(
            home: Scaffold(body: UsersArqueoFilterBar()),
          ),
        ),
      );

      OutlinedButton usersButton() => tester.widget<OutlinedButton>(
        find.ancestor(
          of: find.byIcon(Icons.groups_2_outlined),
          matching: find.byType(OutlinedButton),
        ),
      );
      DatePickerListTile datePicker() => tester.widget<DatePickerListTile>(
        find.byType(DatePickerListTile),
      );

      expect(usersButton().onPressed, isNotNull);
      expect(datePicker().isActive, isTrue);

      final retry = cubit.retryUser(user);
      await tester.pump();

      expect(cubit.isBusy, isTrue);
      expect(usersButton().onPressed, isNull);
      expect(datePicker().isActive, isFalse);

      retryCompleter.complete(
        _composite([
          _summary('user-1', cashInvoicesTotal: 7_000, cashInvoicesCount: 1),
        ]),
      );
      await retry;
      await tester.pumpAndSettle();

      expect(cubit.isBusy, isFalse);
      expect(usersButton().onPressed, isNotNull);
      expect(datePicker().isActive, isTrue);
      expect(
        (cubit.state as ReadUsersArqueoLoaded).entries.single.summary?.netCash,
        7_000,
      );
    });
  });
}
