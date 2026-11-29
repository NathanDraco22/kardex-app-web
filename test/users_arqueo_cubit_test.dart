import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/cubit/read_users_arqueo_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/widgets/users_arqueo_filter_bar.dart';
import 'package:kardex_app_front/widgets/date_picker_listile.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeReportsDataSource implements ReportsDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeReportsRepository extends ReportsRepository {
  _FakeReportsRepository(this.handler) : super(_FakeReportsDataSource());

  final Future<TotalsResult> Function(TotalsQueryParams params) handler;

  @override
  Future<TotalsResult> getTotalResultsByDateRange(TotalsQueryParams params) {
    return handler(params);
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

TotalsResult _totals({
  int cashInvoiceTotal = 0,
  int cashInvoiceCount = 0,
}) {
  return TotalsResult(
    branchId: 'branch-1',
    receipts: const [],
    detailReceipts: const [],
    invoices: [
      if (cashInvoiceTotal > 0)
        InvoiceTotals(
          paymentType: 'cash',
          total: cashInvoiceTotal,
          totalCost: 0,
          count: cashInvoiceCount,
        ),
    ],
    detailInvoices: const [],
  );
}

void main() {
  group('ReadUsersArqueoCubit', () {
    test('carga dos usuarios en paralelo y calcula sus resúmenes', () async {
      final requestedUserIds = <String>[];
      final repository = _FakeReportsRepository((params) async {
        requestedUserIds.add(params.userId!);
        return _totals(
          cashInvoiceTotal: params.userId == 'user-1' ? 10_000 : 20_000,
          cashInvoiceCount: 1,
        );
      });
      final cubit = ReadUsersArqueoCubit(
        reportsRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );

      await cubit.setUsers([_user('user-1', 'Ana'), _user('user-2', 'Luis')]);
      await cubit.loadReports('branch-1');

      final state = cubit.state;
      expect(state, isA<ReadUsersArqueoLoaded>());
      final entries = (state as ReadUsersArqueoLoaded).entries;
      expect(entries, hasLength(2));
      expect(entries[0].user.id, 'user-1');
      expect(entries[0].summary?.netCash, 10_000);
      expect(entries[1].user.id, 'user-2');
      expect(entries[1].summary?.netCash, 20_000);
      expect(entries.every((entry) => !entry.hasError), isTrue);
      expect(requestedUserIds, containsAll(['user-1', 'user-2']));
    });

    test('sin usuarios seleccionados emite una lista vacía y no consulta', () async {
      var calls = 0;
      final repository = _FakeReportsRepository((params) async {
        calls++;
        return _totals();
      });
      final cubit = ReadUsersArqueoCubit(reportsRepository: repository);

      await cubit.loadReports('branch-1');

      final state = cubit.state;
      expect(state, isA<ReadUsersArqueoLoaded>());
      expect((state as ReadUsersArqueoLoaded).entries, isEmpty);
      expect(calls, 0);
    });

    test('un error por usuario no tumba el resto de la carga', () async {
      final repository = _FakeReportsRepository((params) async {
        if (params.userId == 'user-1') {
          throw Exception('fallo de red');
        }
        return _totals(cashInvoiceTotal: 5_000, cashInvoiceCount: 1);
      });
      final cubit = ReadUsersArqueoCubit(
        reportsRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );

      await cubit.setUsers([_user('user-1', 'Ana'), _user('user-2', 'Luis')]);
      await cubit.loadReports('branch-1');

      final state = cubit.state as ReadUsersArqueoLoaded;
      expect(state.entries, hasLength(2));
      expect(state.entries[0].hasError, isTrue);
      expect(state.entries[0].error, contains('fallo de red'));
      expect(state.entries[1].hasError, isFalse);
      expect(state.entries[1].summary?.netCash, 5_000);
    });

    test('reintenta solo el usuario que falló', () async {
      var failFirstAttempt = true;
      final repository = _FakeReportsRepository((params) async {
        if (params.userId == 'user-1' && failFirstAttempt) {
          failFirstAttempt = false;
          throw Exception('timeout');
        }
        return _totals(cashInvoiceTotal: 7_000, cashInvoiceCount: 1);
      });
      final cubit = ReadUsersArqueoCubit(
        reportsRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );
      final user = _user('user-1', 'Ana');

      await cubit.setUsers([user]);
      await cubit.loadReports('branch-1');
      expect((cubit.state as ReadUsersArqueoLoaded).entries.single.hasError, isTrue);

      await cubit.retryUser(user);

      final entry = (cubit.state as ReadUsersArqueoLoaded).entries.single;
      expect(entry.hasError, isFalse);
      expect(entry.summary?.netCash, 7_000);
    });

    test('clearSelection deja el estado cargado vacío', () async {
      final repository = _FakeReportsRepository((params) async => _totals());
      final cubit = ReadUsersArqueoCubit(reportsRepository: repository);

      await cubit.setUsers([_user('user-1', 'Ana')]);
      cubit.clearSelection();

      final state = cubit.state as ReadUsersArqueoLoaded;
      expect(state.entries, isEmpty);
      expect(cubit.selectedUsers, isEmpty);
    });

    test('los getters del estado consolidan exitosos y errores', () {
      final result = _totals(cashInvoiceTotal: 1_000, cashInvoiceCount: 1);
      final loaded = ReadUsersArqueoLoaded([
        UsersArqueoEntry.success(
          user: _user('user-1', 'Ana'),
          result: result,
          summary: const UserCashArqueoSummary(
            cashInvoicesTotal: 1_000,
            cashInvoicesCount: 1,
          ),
        ),
        UsersArqueoEntry.success(
          user: _user('user-2', 'Luis'),
          result: result,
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
      final firstLoadCompleter = Completer<TotalsResult>();
      var calls = 0;
      final repository = _FakeReportsRepository((params) {
        calls++;
        if (calls == 1) return firstLoadCompleter.future;
        return Future.value(
          _totals(cashInvoiceTotal: 6_000, cashInvoiceCount: 1),
        );
      });
      final cubit = ReadUsersArqueoCubit(
        reportsRepository: repository,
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
        _totals(cashInvoiceTotal: 1_000, cashInvoiceCount: 1),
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
      final retryCompleter = Completer<TotalsResult>();
      var calls = 0;
      final requestedDates = <DateTime>[];
      final repository = _FakeReportsRepository((params) {
        calls++;
        requestedDates.add(params.startDate!);
        if (calls == 1) {
          return Future.value(
            _totals(cashInvoiceTotal: 1_000, cashInvoiceCount: 1),
          );
        }
        if (calls == 2) return retryCompleter.future;
        return Future.value(
          _totals(cashInvoiceTotal: 9_000, cashInvoiceCount: 1),
        );
      });
      final cubit = ReadUsersArqueoCubit(
        reportsRepository: repository,
        initialDate: DateTime(2026, 11, 28),
      );
      final user = _user('user-1', 'Ana');

      await cubit.setUsers([user]);
      await cubit.loadReports('branch-1');
      expect(cubit.isBusy, isFalse);
      expect(
        (cubit.state as ReadUsersArqueoLoaded).entries.single.summary?.netCash,
        1_000,
      );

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
        _totals(cashInvoiceTotal: 7_000, cashInvoiceCount: 1),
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
      final loadCompleter = Completer<TotalsResult>();
      final repository = _FakeReportsRepository(
        (params) => loadCompleter.future,
      );
      final cubit = ReadUsersArqueoCubit(
        reportsRepository: repository,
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

      loadCompleter.complete(_totals());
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
      final retryCompleter = Completer<TotalsResult>();
      var calls = 0;
      final repository = _FakeReportsRepository((params) {
        calls++;
        if (calls == 1) {
          return Future.value(
            _totals(cashInvoiceTotal: 1_000, cashInvoiceCount: 1),
          );
        }
        return retryCompleter.future;
      });
      final cubit = ReadUsersArqueoCubit(
        reportsRepository: repository,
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
        _totals(cashInvoiceTotal: 7_000, cashInvoiceCount: 1),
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
