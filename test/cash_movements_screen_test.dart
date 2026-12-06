import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/cash_movements/cash_movements_screen.dart';
import 'package:kardex_app_front/src/modules/commercial/cash_movements/widgets/cash_movements_summary_cards.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_state.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/user_dropdown_selector.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeShiftCashMovementsDataSource
    implements ShiftCashMovementsDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShiftCashMovementsRepository extends ShiftCashMovementsRepository {
  _FakeShiftCashMovementsRepository(this.movements)
      : super(_FakeShiftCashMovementsDataSource());

  final List<ShiftCashMovementInDb> movements;
  ShiftCashMovementQueryParams? lastParams;

  @override
  Future<List<ShiftCashMovementInDb>> getAllShiftCashMovements([
    ShiftCashMovementQueryParams? params,
  ]) async {
    lastParams = params;
    return movements;
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBranchesRepository implements BranchesRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeServinRepository implements ServinRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShiftsRepository implements ShiftsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUsersRepository implements UsersRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AuthCubit _createAuthCubit({
  required String userId,
  required String roleName,
}) {
  final cubit = AuthCubit(
    authRepository: _FakeAuthRepository(),
    branchesRepository: _FakeBranchesRepository(),
    servinRepository: _FakeServinRepository(),
  );
  final branch = BranchInDb(
    id: 'branch-1',
    name: 'Sucursal Central',
    idCard: 'J0310000000000',
    address: 'Managua',
    email: 'test@example.com',
    phone: '88888888',
    createdAt: DateTime(2026),
  );
  cubit.emit(
    Authenticated(
      LoginResponse(
        accessToken: 'token',
        user: UserInDbWithRole(
          id: userId,
          username: userId,
          password: '',
          role: roleName,
          branches: const ['branch-1'],
          createdAt: DateTime(2026),
          userRole: UserRole(name: roleName, access: const []),
        ),
      ),
      branch,
      [branch],
      Servin(
        name: 'Test Servin',
        nickname: 'test',
        url: 'https://example.com',
        isActive: true,
        isUsingExpirationDate: true,
      ),
    ),
  );
  return cubit;
}

ShiftCashMovementInDb _makeMovement({
  required String id,
  required CashMovementType type,
  required int amount,
  required DateTime createdAt,
  String userId = 'user-1',
  String? reason,
}) {
  return ShiftCashMovementInDb(
    id: id,
    docNumber: 'CM-$id',
    branchId: 'branch-1',
    type: type,
    amount: amount,
    reason: reason ?? 'Movimiento $id',
    createdBy: UserInfo(id: userId, name: 'Usuario $userId'),
    createdAt: createdAt,
  );
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  test('CashMovementsSummary calcula entradas, salidas y neto', () {
    final now = DateTime.now();
    final summary = CashMovementsSummary.fromMovements([
      _makeMovement(
        id: '1',
        type: CashMovementType.inMovement,
        amount: 50000,
        createdAt: now,
      ),
      _makeMovement(
        id: '2',
        type: CashMovementType.outMovement,
        amount: 15000,
        createdAt: now,
      ),
    ]);

    expect(summary.totalIn, 50000);
    expect(summary.totalOut, 15000);
    expect(summary.net, 35000);
    expect(summary.countIn, 1);
    expect(summary.countOut, 1);
    expect(summary.totalCount, 2);
  });

  test('CashMovementsSummary separa saldo inicial y lo incluye en el neto', () {
    final now = DateTime.now();
    final summary = CashMovementsSummary.fromMovements([
      _makeMovement(
        id: 'open',
        type: CashMovementType.inMovement,
        amount: 30000,
        createdAt: now,
        reason: 'Saldo Inicial',
      ),
      _makeMovement(
        id: '1',
        type: CashMovementType.inMovement,
        amount: 50000,
        createdAt: now,
      ),
      _makeMovement(
        id: '2',
        type: CashMovementType.outMovement,
        amount: 15000,
        createdAt: now,
      ),
    ]);

    expect(summary.initialBalanceTotal, 30000);
    expect(summary.initialBalanceCount, 1);
    expect(summary.totalIn, 50000);
    expect(summary.countIn, 1);
    expect(summary.totalOut, 15000);
    expect(summary.net, 65000);
    expect(summary.totalCount, 3);
  });

  test('ReadShiftCashMovementsCubit.updateFilters envía rango, tipo y limit',
      () async {
    final now = DateTime(2026, 12, 6, 10);
    final mIn = _makeMovement(
      id: '1',
      type: CashMovementType.inMovement,
      amount: 10000,
      createdAt: now,
    );
    final mOut = _makeMovement(
      id: '2',
      type: CashMovementType.outMovement,
      amount: 4000,
      createdAt: now,
    );
    final repo = _FakeShiftCashMovementsRepository([mIn, mOut]);
    final cubit = ReadShiftCashMovementsCubit(
      repository: repo,
      branchId: 'branch-1',
      limit: 0,
    );

    final start = DateTime(2026, 12, 1).millisecondsSinceEpoch;
    final end = DateTime(2026, 12, 6, 23, 59, 59, 999).millisecondsSinceEpoch;

    await cubit.updateFilters(
      startDate: start,
      endDate: end,
      type: CashMovementType.inMovement,
      createdBy: 'user-1',
      limit: 0,
    );

    expect(repo.lastParams?.startDate, start);
    expect(repo.lastParams?.endDate, end);
    expect(repo.lastParams?.type, CashMovementType.inMovement);
    expect(repo.lastParams?.createdBy, 'user-1');
    expect(repo.lastParams?.limit, 0);

    final state = cubit.state as ReadShiftCashMovementsLoaded;
    expect(state.movements.map((e) => e.id).toList(), ['1']);

    await cubit.close();
  });

  testWidgets('CashMovementsScreen muestra resumen y oculta selector de usuario para rol no Admin',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final movements = [
      _makeMovement(
        id: '1',
        type: CashMovementType.inMovement,
        amount: 25000,
        createdAt: now,
      ),
      _makeMovement(
        id: '2',
        type: CashMovementType.outMovement,
        amount: 5000,
        createdAt: now,
      ),
    ];

    final authCubit = _createAuthCubit(userId: 'user-1', roleName: 'Cajero');
    final settingsCubit = AppSettingsCubit(_FakeAppSettingsRepository());
    settingsCubit.emit(
      AppSettingsLoaded(const AppSettingModel(id: 'app-1', createdAt: 0)),
    );

    getIt.registerSingleton<AuthCubit>(authCubit);
    getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

    final cashRepo = _FakeShiftCashMovementsRepository(movements);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ShiftCashMovementsRepository>.value(
            value: cashRepo,
          ),
          RepositoryProvider<ShiftsRepository>.value(
            value: _FakeShiftsRepository(),
          ),
          RepositoryProvider<BranchesRepository>.value(
            value: _FakeBranchesRepository(),
          ),
          RepositoryProvider<UsersRepository>.value(
            value: _FakeUsersRepository(),
          ),
        ],
        child: const MaterialApp(
          home: CashMovementsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Movimientos de Caja'), findsOneWidget);
    expect(find.text('Entradas'), findsWidgets);
    expect(find.text('Salidas'), findsWidgets);
    expect(find.text('Neto del período'), findsOneWidget);
    expect(find.text('Movimiento 1'), findsOneWidget);
    expect(find.text('Movimiento 2'), findsOneWidget);
    expect(find.byType(UserDropdownSelector), findsNothing);
  });

  testWidgets('CashMovementsScreen muestra selector de usuario para Admin',
      (tester) async {
    final authCubit = _createAuthCubit(userId: 'admin-1', roleName: 'Admin');
    final settingsCubit = AppSettingsCubit(_FakeAppSettingsRepository());
    settingsCubit.emit(
      AppSettingsLoaded(const AppSettingModel(id: 'app-1', createdAt: 0)),
    );

    getIt.registerSingleton<AuthCubit>(authCubit);
    getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

    final cashRepo = _FakeShiftCashMovementsRepository(const []);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ShiftCashMovementsRepository>.value(
            value: cashRepo,
          ),
          RepositoryProvider<ShiftsRepository>.value(
            value: _FakeShiftsRepository(),
          ),
          RepositoryProvider<BranchesRepository>.value(
            value: _FakeBranchesRepository(),
          ),
          RepositoryProvider<UsersRepository>.value(
            value: _FakeUsersRepository(),
          ),
        ],
        child: const MaterialApp(
          home: CashMovementsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UserDropdownSelector), findsOneWidget);
  });
}
