import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_state.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/cubits/shift/shift_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/shifts/widgets/shift_cash_movements_icon_button.dart';
import 'package:kardex_app_front/src/modules/home/data/home_shortcut_resolver.dart';
import 'package:kardex_app_front/widgets/gates/gates.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAppSettingsDataSource implements AppSettingsDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAppSettingsRepository extends AppSettingsRepository {
  _FakeAppSettingsRepository() : super(_FakeAppSettingsDataSource());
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

class _FakeShiftsDataSource implements ShiftsDataSource {
  @override
  Future<Map<String, dynamic>?> getActiveShiftByUser(String userId) async =>
      null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShiftsRepository extends ShiftsRepository {
  _FakeShiftsRepository() : super(_FakeShiftsDataSource());
}

class _FakeShiftCubit extends ShiftCubit {
  _FakeShiftCubit({required super.shiftsRepository, this.openShiftBranchId});

  String? openShiftBranchId;

  @override
  bool get isOpenInCurrentBranch {
    if (openShiftBranchId == null || !getIt.isRegistered<AuthCubit>()) {
      return false;
    }
    return openShiftBranchId == getIt<AuthCubit>().currentBranchId;
  }
}

AuthCubit _createTestAuthCubit() {
  return AuthCubit(
    authRepository: _FakeAuthRepository(),
    branchesRepository: _FakeBranchesRepository(),
    servinRepository: _FakeServinRepository(),
  );
}

AppSettingsCubit _createTestAppSettingsCubit() {
  return AppSettingsCubit(_FakeAppSettingsRepository());
}

Authenticated _buildAuthenticated({
  String userId = 'user-1',
  String branchId = 'branch-1',
  List<String> access = const [],
  bool isUsingExpirationDate = true,
}) {
  final branch = BranchInDb(
    id: branchId,
    name: 'Sucursal Central',
    idCard: 'J0310000000000',
    address: 'Managua',
    email: 'test@example.com',
    phone: '88888888',
    createdAt: DateTime(2026),
  );

  return Authenticated(
    LoginResponse(
      accessToken: 'token',
      user: UserInDbWithRole(
        id: userId,
        username: userId,
        password: '',
        role: 'Tester',
        branches: [branchId],
        createdAt: DateTime(2026),
        userRole: UserRole(name: 'Tester', access: access),
      ),
    ),
    branch,
    [branch],
    Servin(
      name: 'Test Servin',
      nickname: 'test',
      url: 'https://example.com',
      isActive: true,
      isUsingExpirationDate: isUsingExpirationDate,
    ),
  );
}

AppSettingModel _buildAppSettings({
  bool useOrders = true,
  bool useQuotations = true,
  bool useShifts = false,
  bool useExpirationDates = true,
  PurchaseEntrySettings purchaseEntries = PurchaseEntrySettings.defaults,
}) {
  return AppSettingModel.fromJson({
    'id': 'Default',
    'createdAt': 1000,
    'useOrders': useOrders,
    'useQuotations': useQuotations,
    'useShifts': useShifts,
    'useExpirationDates': useExpirationDates,
    'purchaseEntries': purchaseEntries.toJson(),
  });
}

Widget _wrapWithApp(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  tearDown(() async {
    await getIt.reset();
  });

  group('Gate y combinadores base', () {
    testWidgets('evalúa múltiples filtros en modo all (AND) y any (OR)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          Column(
            children: [
              Gate(
                filters: [
                  PredicateGateFilter((_) => true),
                  PredicateGateFilter((_) => false),
                ],
                fallback: const Text('Bloqueado AND'),
                child: const Text('Permitido AND'),
              ),
              Gate(
                matchMode: GateMatchMode.any,
                filters: [
                  PredicateGateFilter((_) => false),
                  PredicateGateFilter((_) => true),
                ],
                fallback: const Text('Bloqueado OR'),
                child: const Text('Permitido OR'),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Bloqueado AND'), findsOneWidget);
      expect(find.text('Permitido AND'), findsNothing);
      expect(find.text('Permitido OR'), findsOneWidget);
      expect(find.text('Bloqueado OR'), findsNothing);
    });

    testWidgets('soporta AnyGateFilter, NotGateFilter y fallback por filtro', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          Column(
            children: [
              Gate(
                filters: [
                  AnyGateFilter([
                    PredicateGateFilter((_) => false),
                    PredicateGateFilter((_) => true),
                  ]),
                  NotGateFilter(PredicateGateFilter((_) => false)),
                ],
                child: const Text('Combinado OK'),
              ),
              Gate(
                filters: [
                  PredicateGateFilter(
                    (_) => false,
                    fallback: const Text('Fallback del primer filtro'),
                  ),
                  PredicateGateFilter(
                    (_) => false,
                    fallback: const Text('Fallback del segundo filtro'),
                  ),
                ],
                fallback: const Text('Fallback general'),
                child: const Text('No visible'),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Combinado OK'), findsOneWidget);
      expect(find.text('Fallback del primer filtro'), findsOneWidget);
      expect(find.text('Fallback del segundo filtro'), findsNothing);
      expect(find.text('Fallback general'), findsNothing);
    });

    testWidgets('aplica width y height cuando se especifican', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          Gate(
            width: 120,
            height: 44,
            filters: [PredicateGateFilter((_) => false)],
            child: const Text('Oculto'),
          ),
        ),
      );

      final sizedBox = tester.widget<SizedBox>(find.byType(SizedBox).first);
      expect(sizedBox.width, 120);
      expect(sizedBox.height, 44);
    });
  });

  group('Filtros de dominio y reactividad', () {
    testWidgets(
      'OrdersGateFilter, QuotationsGateFilter y ShiftsGateFilter reaccionan a AppSettingsCubit',
      (tester) async {
        final settingsCubit = _createTestAppSettingsCubit();
        addTearDown(settingsCubit.close);
        getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

        settingsCubit.emit(
          AppSettingsLoaded(
            _buildAppSettings(
              useOrders: false,
              useQuotations: true,
              useShifts: false,
            ),
          ),
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const Column(
              children: [
                Gate(
                  filters: [OrdersGateFilter()],
                  child: Text('Órdenes'),
                ),
                Gate(
                  filters: [QuotationsGateFilter()],
                  child: Text('Cotizaciones'),
                ),
                Gate(
                  filters: [
                    AnyGateFilter([
                      QuotationsGateFilter(),
                      OrdersGateFilter(),
                    ]),
                  ],
                  child: Text('Cotizaciones u Órdenes'),
                ),
                Gate(
                  filters: [ShiftsGateFilter()],
                  child: Text('Turnos'),
                ),
                Gate(
                  filters: [CashMovementsGateFilter()],
                  child: Text('Movimientos de caja'),
                ),
              ],
            ),
          ),
        );

        expect(find.text('Órdenes'), findsNothing);
        expect(find.text('Cotizaciones'), findsOneWidget);
        expect(find.text('Cotizaciones u Órdenes'), findsOneWidget);
        expect(find.text('Turnos'), findsNothing);
        expect(find.text('Movimientos de caja'), findsOneWidget);

        settingsCubit.emit(
          AppSettingsLoaded(
            _buildAppSettings(
              useOrders: true,
              useQuotations: false,
              useShifts: true,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Órdenes'), findsOneWidget);
        expect(find.text('Cotizaciones'), findsNothing);
        expect(find.text('Cotizaciones u Órdenes'), findsOneWidget);
        expect(find.text('Turnos'), findsOneWidget);
        expect(find.text('Movimientos de caja'), findsNothing);
      },
    );

    testWidgets(
      'PurchaseEntriesGateFilter exige sesión y purchaseEntries.enabled',
      (tester) async {
        final settingsCubit = _createTestAppSettingsCubit();
        final authCubit = _createTestAuthCubit();
        addTearDown(settingsCubit.close);
        addTearDown(authCubit.close);
        getIt.registerSingleton<AppSettingsCubit>(settingsCubit);
        getIt.registerSingleton<AuthCubit>(authCubit);

        settingsCubit.emit(
          AppSettingsLoaded(
            _buildAppSettings(
              purchaseEntries: const PurchaseEntrySettings(),
            ),
          ),
        );
        authCubit.emit(_buildAuthenticated());

        await tester.pumpWidget(
          _wrapWithApp(
            const Gate(
              filters: [PurchaseEntriesGateFilter()],
              fallback: Text('Módulo apagado'),
              child: Text('Entradas por Compra'),
            ),
          ),
        );

        expect(find.text('Entradas por Compra'), findsNothing);
        expect(find.text('Módulo apagado'), findsOneWidget);

        settingsCubit.emit(
          AppSettingsLoaded(
            _buildAppSettings(
              purchaseEntries: const PurchaseEntrySettings(enabled: true),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Entradas por Compra'), findsOneWidget);
        expect(find.text('Módulo apagado'), findsNothing);

        authCubit.emit(Unauthenticated());
        await tester.pumpAndSettle();

        expect(find.text('Entradas por Compra'), findsNothing);
      },
    );

    testWidgets(
      'CashMovementsGateFilter deniega mientras los settings no están cargados',
      (tester) async {
        final settingsCubit = _createTestAppSettingsCubit();
        addTearDown(settingsCubit.close);
        getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

        late BuildContext builderContext;
        await tester.pumpWidget(
          _wrapWithApp(
            Builder(
              builder: (context) {
                builderContext = context;
                return const Gate(
                  filters: [CashMovementsGateFilter()],
                  child: Text('Movimientos sin turno'),
                );
              },
            ),
          ),
        );

        expect(find.text('Movimientos sin turno'), findsNothing);

        settingsCubit.emit(
          AppSettingsLoaded(_buildAppSettings(useShifts: false)),
        );
        await tester.pump();
        expect(find.text('Movimientos sin turno'), findsOneWidget);

        settingsCubit.emit(
          AppSettingsLoaded(_buildAppSettings(useShifts: true)),
        );
        expect(settingsCubit.policy.useShifts, isTrue);
        expect(
          const CashMovementsGateFilter().isAllowed(builderContext),
          isFalse,
        );
        await tester.pumpAndSettle();
        expect(find.text('Movimientos sin turno'), findsNothing);
      },
    );

    testWidgets(
      'ExpirationDateGateFilter valida servin.isUsingExpirationDate y AppSettings',
      (tester) async {
        final authCubit = _createTestAuthCubit();
        final settingsCubit = _createTestAppSettingsCubit();
        addTearDown(authCubit.close);
        addTearDown(settingsCubit.close);
        getIt.registerSingleton<AuthCubit>(authCubit);
        getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

        authCubit.emit(_buildAuthenticated(isUsingExpirationDate: false));
        settingsCubit.emit(
          AppSettingsLoaded(_buildAppSettings(useExpirationDates: true)),
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const Gate(
              filters: [ExpirationDateGateFilter()],
              child: Text('Caducidad'),
            ),
          ),
        );

        expect(find.text('Caducidad'), findsNothing);

        authCubit.emit(_buildAuthenticated(isUsingExpirationDate: true));
        await tester.pumpAndSettle();
        expect(find.text('Caducidad'), findsOneWidget);

        settingsCubit.emit(
          AppSettingsLoaded(_buildAppSettings(useExpirationDates: false)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Caducidad'), findsNothing);
      },
    );

    testWidgets(
      'RolePermissionGateFilter y RootUserGateFilter evalúan permisos y root',
      (tester) async {
        final authCubit = _createTestAuthCubit();
        addTearDown(authCubit.close);
        getIt.registerSingleton<AuthCubit>(authCubit);

        authCubit.emit(
          _buildAuthenticated(
            userId: 'cashier-1',
            access: [CommercialSubModules.createInvoice.name],
          ),
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const Column(
              children: [
                Gate(
                  filters: [
                    RolePermissionGateFilter(
                      permissions: [CommercialSubModules.createInvoice],
                    ),
                  ],
                  child: Text('Facturar'),
                ),
                Gate(
                  filters: [
                    RolePermissionGateFilter(
                      permissions: [CommercialSubModules.orders],
                      mode: PermissionMode.blacklist,
                    ),
                  ],
                  child: Text('Sin permiso orders'),
                ),
                Gate(
                  filters: [
                    RootUserGateFilter(fallback: Text('Solo root')),
                    RolePermissionGateFilter(
                      permissions: [Modules.settings],
                      fallback: Text('Sin permiso settings'),
                    ),
                  ],
                  child: Text('Importaciones'),
                ),
              ],
            ),
          ),
        );

        expect(find.text('Facturar'), findsOneWidget);
        expect(find.text('Sin permiso orders'), findsOneWidget);
        expect(find.text('Solo root'), findsOneWidget);
        expect(find.text('Importaciones'), findsNothing);

        authCubit.emit(_buildAuthenticated(userId: 'root'));
        await tester.pump();

        expect(find.text('Importaciones'), findsOneWidget);
        expect(find.text('Solo root'), findsNothing);
      },
    );

    testWidgets(
      'HomeShortcutResolver evalúa HomeSubmoduleItem.gates correctamente',
      (tester) async {
        final authCubit = _createTestAuthCubit();
        final settingsCubit = _createTestAppSettingsCubit();
        addTearDown(authCubit.close);
        addTearDown(settingsCubit.close);
        getIt.registerSingleton<AuthCubit>(authCubit);
        getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

        authCubit.emit(
          _buildAuthenticated(
            userId: 'seller-1',
            access: [
              Modules.commercial.name,
              Modules.settings.name,
              CommercialSubModules.orders.name,
            ],
            isUsingExpirationDate: false,
          ),
        );
        settingsCubit.emit(
          AppSettingsLoaded(
            _buildAppSettings(
              useOrders: true,
              useQuotations: false,
              useShifts: false,
              useExpirationDates: true,
            ),
          ),
        );

        late HomeShortcutResolver resolver;
        await tester.pumpWidget(
          _wrapWithApp(
            Builder(
              builder: (context) {
                resolver = HomeShortcutResolver.build(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        expect(resolver.canAccess('current-orders'), isTrue);
        expect(resolver.canAccess('quotation-order-search'), isTrue);
        expect(resolver.canAccess('proforma-history'), isFalse);
        expect(resolver.canAccess('expiration-logs'), isFalse);
        expect(resolver.canAccess(RouteNames.imports), isFalse);
      },
    );
  });

  group('ShiftCashMovementsIconButton', () {
    testWidgets('reaparece cuando cargan settings sin turnos', (tester) async {
      final settingsCubit = _createTestAppSettingsCubit();
      addTearDown(settingsCubit.close);
      getIt.registerSingleton<AppSettingsCubit>(settingsCubit);

      await tester.pumpWidget(
        _wrapWithApp(ShiftCashMovementsIconButton(onPressed: () {})),
      );
      expect(find.byIcon(Icons.swap_vert_rounded), findsNothing);

      settingsCubit.emit(
        AppSettingsLoaded(_buildAppSettings(useShifts: false)),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.swap_vert_rounded), findsOneWidget);
    });

    testWidgets('reacciona al cambio de sucursal con turnos activos', (
      tester,
    ) async {
      final settingsCubit = _createTestAppSettingsCubit();
      final authCubit = _createTestAuthCubit();
      final shiftCubit = _FakeShiftCubit(
        shiftsRepository: _FakeShiftsRepository(),
        openShiftBranchId: 'branch-1',
      );
      addTearDown(settingsCubit.close);
      addTearDown(authCubit.close);
      addTearDown(shiftCubit.close);
      getIt.registerSingleton<AppSettingsCubit>(settingsCubit);
      getIt.registerSingleton<AuthCubit>(authCubit);
      getIt.registerSingleton<ShiftCubit>(shiftCubit);

      settingsCubit.emit(
        AppSettingsLoaded(_buildAppSettings(useShifts: true)),
      );
      authCubit.emit(_buildAuthenticated());

      await tester.pumpWidget(
        _wrapWithApp(ShiftCashMovementsIconButton(onPressed: () {})),
      );
      expect(find.byIcon(Icons.swap_vert_rounded), findsOneWidget);

      authCubit.emit(_buildAuthenticated(branchId: 'branch-2'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.swap_vert_rounded), findsNothing);

      authCubit.emit(_buildAuthenticated(branchId: 'branch-1'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.swap_vert_rounded), findsOneWidget);
    });
  });
}
