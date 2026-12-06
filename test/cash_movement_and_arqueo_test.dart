import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/adapters.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/sale_terminal/shared_actions.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/cubit/shift_cash_movement_cubit/read_shift_cash_movements_state.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/dialogs/cash_movements_list_dialog.dart';
import 'package:kardex_app_front/src/modules/home/data/home_modules_registry.dart';
import 'package:kardex_app_front/src/tools/printers/cash_movement_printer.dart';
import 'package:kardex_app_front/src/tools/printers/paper_settings.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeShiftCashMovementsDataSource implements ShiftCashMovementsDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShiftCashMovementsRepository extends ShiftCashMovementsRepository {
  _FakeShiftCashMovementsRepository(this.movements) : super(_FakeShiftCashMovementsDataSource());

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

AuthCubit _createAuthCubitForTest({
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

ShiftCashMovementInDb _movement({
  required String id,
  String? shiftId,
  String branchId = 'branch-1',
  String createdById = 'u-1',
  int createdAt = 1700000000000,
}) {
  return ShiftCashMovementInDb(
    id: id,
    branchId: branchId,
    shiftId: shiftId,
    docNumber: id,
    type: CashMovementType.inMovement,
    amount: 1000,
    reason: 'Fondo adicional',
    createdBy: UserInfo(id: createdById, name: createdById),
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
  );
}

List<String> _movementIds(ReadShiftCashMovementsCubit cubit) {
  return (cubit.state as ReadShiftCashMovementsLoaded).movements.map((movement) => movement.id).toList();
}

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('cash_movement_test_');
    Hive.init(tempDir.path);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('TotalsResult shiftCashMovements', () {
    test('deserializa shiftCashMovements y mantiene default vacío', () {
      final emptyResult = TotalsResult.fromJson({
        'branchId': 'branch-1',
        'receipts': [],
        'detailReceipts': [],
        'invoices': [],
        'detailInvoices': [],
      });
      expect(emptyResult.shiftCashMovements, isEmpty);

      final withMovements = TotalsResult.fromJson({
        'branchId': 'branch-1',
        'receipts': [],
        'detailReceipts': [],
        'invoices': [],
        'detailInvoices': [],
        'shiftCashMovements': [
          {
            'id': 'mov-1',
            'branchId': 'branch-1',
            'shiftId': 'shift-1',
            'docNumber': 'MOV-001',
            'type': 'out',
            'amount': 2500,
            'reason': 'Garrafón de agua',
            'registerAsExpense': false,
            'createdBy': {'id': 'u-1', 'name': 'Cajero 1'},
            'createdAt': 1700000000000,
          },
        ],
      });

      expect(withMovements.shiftCashMovements, hasLength(1));
      expect(withMovements.shiftCashMovements.first.type, CashMovementType.outMovement);
      expect(withMovements.shiftCashMovements.first.amount, 2500);
      expect(withMovements.shiftCashMovements.first.reason, 'Garrafón de agua');
      expect(withMovements.shiftCashMovements.first.shiftId, 'shift-1');
    });

    test('deserializa movimientos sin turno con shiftId nulo', () {
      final result = TotalsResult.fromJson({
        'branchId': 'branch-1',
        'receipts': [],
        'detailReceipts': [],
        'invoices': [],
        'detailInvoices': [],
        'shiftCashMovements': [
          {
            'id': 'mov-2',
            'branchId': 'branch-1',
            'docNumber': 'MOV-002',
            'type': 'in',
            'amount': 1200,
            'reason': 'Fondo adicional',
            'createdBy': {'id': 'u-1', 'name': 'Cajero 1'},
            'createdAt': 1700000000000,
          },
        ],
      });

      final movement = result.shiftCashMovements.single;
      expect(movement.shiftId, isNull);
    });
  });

  group('CreateShiftCashMovement', () {
    test('omite shiftId cuando es nulo y lo incluye cuando existe', () {
      const withoutShift = CreateShiftCashMovement(
        branchId: 'branch-1',
        type: CashMovementType.inMovement,
        amount: 1000,
        reason: 'Fondo adicional',
        createdBy: UserInfo(id: 'u-1', name: 'Carlos'),
      );
      const withShift = CreateShiftCashMovement(
        branchId: 'branch-1',
        shiftId: 'shift-1',
        type: CashMovementType.outMovement,
        amount: 500,
        reason: 'Papelería',
        createdBy: UserInfo(id: 'u-1', name: 'Carlos'),
      );

      expect(withoutShift.toJson().containsKey('shiftId'), isFalse);
      expect(withShift.toJson()['shiftId'], 'shift-1');
    });

    test('normaliza shiftId vacío a null en serialización y deserialización', () {
      const emptyShift = CreateShiftCashMovement(
        branchId: 'branch-1',
        shiftId: '',
        type: CashMovementType.inMovement,
        amount: 1000,
        reason: 'Fondo adicional',
        createdBy: UserInfo(id: 'u-1', name: 'Carlos'),
      );
      expect(emptyShift.toJson().containsKey('shiftId'), isFalse);

      final parsed = BaseShiftCashMovement.fromJson({
        'branchId': 'branch-1',
        'shiftId': '',
        'type': 'in',
        'amount': 1000,
        'reason': 'Fondo adicional',
        'createdBy': {'id': 'u-1', 'name': 'Carlos'},
      });
      expect(parsed.shiftId, isNull);
    });
  });

  group('CashMovementPolicy anulación', () {
    const policy = CashMovementPolicy();

    test('movimiento con turno abierto se permite aunque sea de otro usuario', () {
      final decision = policy.deletionDecision(
        authUserId: 'u-2',
        authUserRole: 'Cajero',
        createdById: 'u-1',
        shiftId: 'shift-1',
        isShiftOpen: true,
      );

      expect(decision.allowed, isTrue);
    });

    test('movimiento con turno cerrado se rechaza', () {
      final decision = policy.deletionDecision(
        authUserId: 'u-1',
        authUserRole: 'Cajero',
        createdById: 'u-1',
        shiftId: 'shift-1',
        isShiftOpen: false,
      );

      expect(decision.allowed, isFalse);
      expect(decision.error, CashMovementDeletionError.shiftNotOpen);
    });

    test('sin turno solo permite creador, root o Admin', () {
      bool allowed({
        required String? authUserId,
        required String? authUserRole,
        String createdById = 'u-1',
      }) {
        return policy
            .deletionDecision(
              authUserId: authUserId,
              authUserRole: authUserRole,
              createdById: createdById,
              shiftId: null,
              isShiftOpen: false,
            )
            .allowed;
      }

      expect(allowed(authUserId: 'u-1', authUserRole: 'Cajero'), isTrue);
      expect(allowed(authUserId: 'root', authUserRole: 'Cajero'), isTrue);
      expect(allowed(authUserId: 'u-2', authUserRole: 'Admin'), isTrue);
      expect(allowed(authUserId: 'u-2', authUserRole: 'Cajero'), isFalse);
    });
  });

  group('CashMovementPolicy saldo inicial', () {
    ShiftCashMovementInDb movement({
      String id = 'm-1',
      String reason = 'Saldo Inicial',
      CashMovementType type = CashMovementType.inMovement,
      int amount = 1000,
      bool isDeleted = false,
    }) {
      return ShiftCashMovementInDb(
        id: id,
        branchId: 'branch-1',
        docNumber: id,
        type: type,
        amount: amount,
        reason: reason,
        createdBy: const UserInfo(id: 'u-1', name: 'Carlos'),
        isDeleted: isDeleted,
        createdAt: DateTime(2026, 12, 6),
      );
    }

    test('clasifica el motivo exacto, con mayúsculas y espacios extra', () {
      expect(
        CashMovementPolicy.isOpeningBalance(movement(reason: 'Saldo Inicial')),
        isTrue,
      );
      expect(
        CashMovementPolicy.isOpeningBalance(movement(reason: '  SALDO INICIAL  ')),
        isTrue,
      );
      expect(
        CashMovementPolicy.isOpeningBalance(
          movement(reason: 'Saldo   Inicial'),
        ),
        isTrue,
      );
      expect(
        CashMovementPolicy.isOpeningBalance(movement(reason: 'saldo inicial')),
        isTrue,
      );
    });

    test('una salida con motivo saldo inicial no clasifica', () {
      expect(
        CashMovementPolicy.isOpeningBalance(
          movement(reason: 'Saldo Inicial', type: CashMovementType.outMovement),
        ),
        isFalse,
      );
    });

    test('otro motivo no clasifica', () {
      expect(
        CashMovementPolicy.isOpeningBalance(movement(reason: 'Fondo adicional')),
        isFalse,
      );
      expect(
        CashMovementPolicy.isOpeningBalance(movement(reason: 'Saldo')),
        isFalse,
      );
    });

    test('los helpers ignoran movimientos eliminados', () {
      final movements = [
        movement(id: 'open-1', amount: 5000),
        movement(id: 'open-deleted', amount: 9000, isDeleted: true),
        movement(id: 'regular-1', reason: 'Fondo adicional', amount: 1000),
      ];

      expect(
        CashMovementPolicy.openingBalanceMovements(movements).map((m) => m.id),
        ['open-1'],
      );
      expect(
        CashMovementPolicy.regularMovements(movements).map((m) => m.id),
        ['regular-1'],
      );
      expect(CashMovementPolicy.openingBalanceTotal(movements), 5000);
      expect(CashMovementPolicy.openingBalanceCount(movements), 1);
    });
  });

  group('ReadShiftCashMovementsCubit por usuario', () {
    test('sin shiftId acepta movimientos con y sin turno del usuario', () async {
      final repository = _FakeShiftCashMovementsRepository([
        _movement(id: 'm-1', shiftId: 'shift-1'),
        _movement(id: 'm-2'),
        _movement(id: 'm-3', shiftId: 'shift-2', createdById: 'u-2'),
      ]);
      final cubit = ReadShiftCashMovementsCubit(
        repository: repository,
        branchId: 'branch-1',
        createdBy: 'u-1',
      );
      addTearDown(cubit.close);

      await cubit.loadMovements();
      expect(_movementIds(cubit), ['m-1', 'm-2']);

      repository.notifyItemCreated(_movement(id: 'm-4', shiftId: 'shift-3'));
      await pumpEventQueue();
      expect(_movementIds(cubit), ['m-4', 'm-1', 'm-2']);

      repository.notifyItemCreated(_movement(id: 'm-5', createdById: 'u-2'));
      await pumpEventQueue();
      expect(_movementIds(cubit), ['m-4', 'm-1', 'm-2']);

      repository.notifyItemCreated(_movement(id: 'm-6'));
      await pumpEventQueue();
      expect(_movementIds(cubit), ['m-6', 'm-4', 'm-1', 'm-2']);
    });

    test('con shiftId filtra solo los movimientos de ese turno', () async {
      final repository = _FakeShiftCashMovementsRepository([
        _movement(id: 'm-1', shiftId: 'shift-1'),
        _movement(id: 'm-2', shiftId: 'shift-2'),
        _movement(id: 'm-3'),
      ]);
      final cubit = ReadShiftCashMovementsCubit(
        repository: repository,
        shiftId: 'shift-1',
      );
      addTearDown(cubit.close);

      await cubit.loadMovements();
      expect(_movementIds(cubit), ['m-1']);
    });
  });

  group('generateCashMovementTicketPdf', () {
    test('genera bytes PDF válidos en 80mm y 58mm', () async {
      final branch = BranchInDb(
        id: 'b-1',
        name: 'Sucursal Central',
        idCard: 'J0310000000001',
        address: 'Av. Principal',
        email: 'sucursal@example.com',
        phone: '8888-8888',
        createdAt: DateTime(2026, 1, 1),
      );
      final movement = ShiftCashMovementInDb(
        id: 'm-1',
        branchId: 'b-1',
        shiftId: 's-1',
        docNumber: 'MOV-010',
        type: CashMovementType.inMovement,
        amount: 50000,
        reason: 'Fondo adicional de cambio',
        createdBy: const UserInfo(id: 'u-1', name: 'Carlos'),
        createdAt: DateTime(2026, 11, 24, 10, 30),
      );

      final bytes80 = await generateCashMovementTicketPdf(
        movement,
        branch,
        shiftDocNumber: 'T-005',
        paperSize: PaperSize.mm80,
      );
      final bytes58 = await generateCashMovementTicketPdf(
        movement,
        branch,
        shiftDocNumber: 'T-005',
        paperSize: PaperSize.mm58,
      );

      expect(bytes80, isNotEmpty);
      expect(bytes58, isNotEmpty);
    });

    test('genera PDF sin fila de turno cuando el movimiento no tiene turno', () async {
      final branch = BranchInDb(
        id: 'b-1',
        name: 'Sucursal Central',
        idCard: 'J0310000000001',
        address: 'Av. Principal',
        email: 'sucursal@example.com',
        phone: '8888-8888',
        createdAt: DateTime(2026, 1, 1),
      );
      final movement = ShiftCashMovementInDb(
        id: 'm-2',
        branchId: 'b-1',
        docNumber: 'MOV-011',
        type: CashMovementType.outMovement,
        amount: 2500,
        reason: 'Garrafón de agua',
        createdBy: const UserInfo(id: 'u-1', name: 'Carlos'),
        createdAt: DateTime(2026, 11, 24, 11),
      );

      final bytes = await generateCashMovementTicketPdf(
        movement,
        branch,
        paperSize: PaperSize.mm80,
      );

      expect(movement.shiftId, isNull);
      expect(bytes, isNotEmpty);
    });
  });

  group('Orden de Turnos y Caja en el menú Comercial', () {
    testWidgets('Turnos y Caja aparece en la primera sección junto a Arqueo por Usuario', (
      tester,
    ) async {
      final branch = BranchInDb(
        id: 'b-1',
        name: 'Sucursal Central',
        idCard: 'J0310000000001',
        address: 'Av. Principal',
        email: 'sucursal@example.com',
        phone: '8888-8888',
        isCommerce: true,
        createdAt: DateTime(2026, 1, 1),
      );
      late List<HomeModuleCategory> categories;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              categories = getHomeModuleCategories(context, branch, true);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final commercial = categories.firstWhere(
        (c) => c.id == HomeModuleId.commercial,
      );
      final shiftsIndex = commercial.submodules.indexWhere(
        (s) => s.routeName == RouteNames.shifts,
      );
      final userResultsIndex = commercial.submodules.indexWhere(
        (s) => s.routeName == 'user-operations-results',
      );

      expect(shiftsIndex, isNonNegative);
      expect(userResultsIndex, isNonNegative);
      expect(
        commercial.submodules[shiftsIndex].section,
        'Punto de Venta y Facturación',
      );
      expect(shiftsIndex, lessThan(6));
    });
  });

  group('Rango de Movimientos de Caja por usuario', () {
    test('todayCashMovementRange cubre el día completo', () {
      final range = todayCashMovementRange(
        now: DateTime(2026, 11, 28, 15, 45),
      );

      expect(
        range.startDate,
        DateTime(2026, 11, 28).millisecondsSinceEpoch,
      );
      expect(
        range.endDate,
        DateTime(2026, 11, 28, 23, 59, 59, 999).millisecondsSinceEpoch,
      );
    });

    test('sin turno usa hoy y completa la fecha que falte', () {
      final now = DateTime(2026, 11, 28, 10);
      final onlyStart = DateTime(2026, 11, 27).millisecondsSinceEpoch;

      final partial = resolveCashMovementDateRange(
        hasShift: false,
        startDate: onlyStart,
        now: now,
      );

      expect(partial.startDate, onlyStart);
      expect(
        partial.endDate,
        DateTime(2026, 11, 28, 23, 59, 59, 999).millisecondsSinceEpoch,
      );

      final defaultRange = resolveCashMovementDateRange(
        hasShift: false,
        now: now,
      );

      expect(
        defaultRange.startDate,
        DateTime(2026, 11, 28).millisecondsSinceEpoch,
      );
      expect(
        defaultRange.endDate,
        DateTime(2026, 11, 28, 23, 59, 59, 999).millisecondsSinceEpoch,
      );
    });

    test('el modo turno no añade rango de fechas', () {
      final resolved = resolveCashMovementDateRange(
        hasShift: true,
        startDate: DateTime(2026, 11, 27).millisecondsSinceEpoch,
        endDate: DateTime(2026, 11, 29).millisecondsSinceEpoch,
      );

      expect(resolved.startDate, isNull);
      expect(resolved.endDate, isNull);
    });

    testWidgets('el chip muestra Hoy cuando el rango es el día actual', (
      tester,
    ) async {
      final now = DateTime(2026, 11, 28, 10);
      final range = todayCashMovementRange(now: now);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CashMovementRangeChip(
              startDate: range.startDate,
              endDate: range.endDate,
              now: now,
            ),
          ),
        ),
      );

      expect(find.text('Hoy'), findsOneWidget);
    });

    testWidgets('el chip muestra fecha o rango cuando no es hoy', (
      tester,
    ) async {
      final now = DateTime(2026, 11, 28, 10);
      final customStart = DateTime(2026, 11, 27).millisecondsSinceEpoch;
      final customEnd = DateTime(
        2026,
        11,
        27,
        23,
        59,
        59,
        999,
      ).millisecondsSinceEpoch;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CashMovementRangeChip(
              startDate: customStart,
              endDate: customEnd,
              now: now,
            ),
          ),
        ),
      );

      expect(find.text('27/11/26'), findsOneWidget);
      expect(find.text('Hoy'), findsNothing);

      final multiStart = DateTime(2026, 11, 27).millisecondsSinceEpoch;
      final multiEnd = DateTime(
        2026,
        11,
        29,
        23,
        59,
        59,
        999,
      ).millisecondsSinceEpoch;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CashMovementRangeChip(
              startDate: multiStart,
              endDate: multiEnd,
              now: now,
            ),
          ),
        ),
      );

      expect(find.text('27/11/26 - 29/11/26'), findsOneWidget);
      expect(find.text('Hoy'), findsNothing);
    });
  });

  group('Filtro por usuario en Terminal de Venta sin turnos', () {
    tearDown(() async {
      await getIt.reset();
    });

    testWidgets(
      'openShiftCashMovementsModal con useShifts=false filtra por el usuario loggeado aunque sea Admin',
      (tester) async {
        final authCubit = _createAuthCubitForTest(
          userId: 'admin-1',
          roleName: 'Admin',
        );
        final settingsCubit = AppSettingsCubit(_FakeAppSettingsRepository())
          ..emit(
            AppSettingsLoaded(
              AppSettingModel.fromJson({
                'id': 'Default',
                'createdAt': 1000,
                'useShifts': false,
              }),
            ),
          );
        final repo = _FakeShiftCashMovementsRepository(const []);

        getIt.registerSingleton<AuthCubit>(authCubit);
        getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

        late BuildContext capturedContext;
        await tester.pumpWidget(
          RepositoryProvider<ShiftCashMovementsRepository>.value(
            value: repo,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (ctx) {
                    capturedContext = ctx;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        );

        final dialogFuture = openShiftCashMovementsModal(capturedContext);
        await tester.pumpAndSettle();

        expect(repo.lastParams?.createdBy, 'admin-1');
        expect(repo.lastParams?.branchId, 'branch-1');

        Navigator.of(capturedContext, rootNavigator: true).pop();
        await dialogFuture;
        await authCubit.close();
        await settingsCubit.close();
      },
    );

    testWidgets(
      'showUserCashMovements por defecto mantiene createdBy=null para Admin',
      (tester) async {
        final authCubit = _createAuthCubitForTest(
          userId: 'admin-1',
          roleName: 'Admin',
        );
        final repo = _FakeShiftCashMovementsRepository(const []);

        getIt.registerSingleton<AuthCubit>(authCubit);

        late BuildContext capturedContext;
        await tester.pumpWidget(
          RepositoryProvider<ShiftCashMovementsRepository>.value(
            value: repo,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (ctx) {
                    capturedContext = ctx;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        );

        final dialogFuture = showUserCashMovements(capturedContext);
        await tester.pumpAndSettle();

        expect(repo.lastParams?.createdBy, isNull);
        expect(repo.lastParams?.branchId, 'branch-1');

        Navigator.of(capturedContext, rootNavigator: true).pop();
        await dialogFuture;
        await authCubit.close();
      },
    );

    testWidgets(
      'showUserCashMovements con onlyCurrentUser=true y sin usuario autenticado retorna null sin consultar',
      (tester) async {
        final authCubit = AuthCubit(
          authRepository: _FakeAuthRepository(),
          branchesRepository: _FakeBranchesRepository(),
          servinRepository: _FakeServinRepository(),
        );
        final repo = _FakeShiftCashMovementsRepository(const []);
        getIt.registerSingleton<AuthCubit>(authCubit);

        late BuildContext capturedContext;
        await tester.pumpWidget(
          RepositoryProvider<ShiftCashMovementsRepository>.value(
            value: repo,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (ctx) {
                    capturedContext = ctx;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        );

        final result = await showUserCashMovements(
          capturedContext,
          onlyCurrentUser: true,
        );

        expect(result, isNull);
        expect(repo.lastParams, isNull);
        await authCubit.close();
      },
    );
  });
}
