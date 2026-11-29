import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/multi_user_selection_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeUsersDataSource implements UsersDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUsersRepository extends UsersRepository {
  _FakeUsersRepository(this.users) : super(_FakeUsersDataSource());

  final List<UserInDbWithRole> users;
  String? lastBranchId;

  @override
  Future<List<UserInDbWithRole>> getAllActiveUsers({String? branchId}) async {
    lastBranchId = branchId;
    return users;
  }
}

UserInDbWithRole _user(
  String id,
  String username,
  String role, {
  List<String> branches = const ['branch-1'],
}) {
  return UserInDbWithRole(
    id: id,
    username: username,
    password: 'secret',
    role: role,
    branches: branches,
    createdAt: DateTime(2026, 1, 1),
    userRole: UserRole(name: role, access: const []),
  );
}

void main() {
  testWidgets('permite buscar, seleccionar y aplicar varios usuarios', (
    tester,
  ) async {
    List<UserInDb>? result;
    final repository = _FakeUsersRepository([
      _user('user-1', 'Ana', 'Vendedor'),
      _user('user-2', 'Luis', 'Cajero'),
    ]);

    await tester.pumpWidget(
      RepositoryProvider<UsersRepository>.value(
        value: repository,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await showMultiUserSelectionDialog(
                      context,
                      initialSelection: const [],
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(repository.lastBranchId, isNull);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Luis'), findsOneWidget);
    expect(find.text('Aplicar (0)'), findsOneWidget);

    await tester.tap(find.text('Ana'));
    await tester.pump();
    expect(find.text('Aplicar (1)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Luis');
    await tester.pumpAndSettle();

    expect(find.text('Ana'), findsNothing);
    expect(find.widgetWithText(CheckboxListTile, 'Luis'), findsOneWidget);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Luis'));
    await tester.pump();
    expect(find.text('Aplicar (2)'), findsOneWidget);

    await tester.tap(find.text('Aplicar (2)'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.map((user) => user.id), containsAll(['user-1', 'user-2']));
  });

  testWidgets('incluye al admin autenticado aunque no esté en la sucursal', (
    tester,
  ) async {
    List<UserInDb>? result;
    final admin = _user(
      'admin-1',
      'Admin',
      'Admin',
      branches: const ['branch-2'],
    );
    final repository = _FakeUsersRepository([
      _user('user-1', 'Ana', 'Vendedor'),
    ]);

    await tester.pumpWidget(
      RepositoryProvider<UsersRepository>.value(
        value: repository,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await showMultiUserSelectionDialog(
                      context,
                      initialSelection: const [],
                      currentUser: admin,
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(CheckboxListTile), findsNWidgets(2));
    final firstTile = tester.widget<CheckboxListTile>(
      find.byType(CheckboxListTile).first,
    );
    expect((firstTile.title as Text).data, 'Admin');
    expect(find.text('Ana'), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    expect(find.text('Aplicar (1)'), findsOneWidget);

    await tester.tap(find.text('Aplicar (1)'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.map((user) => user.id), contains('admin-1'));
  });

  testWidgets('la búsqueda global incluye usuarios de otras sucursales', (
    tester,
  ) async {
    List<UserInDb>? result;
    final repository = _FakeUsersRepository([
      _user('user-1', 'Ana', 'Vendedor'),
      _user('user-2', 'Otra', 'Cajero', branches: const ['branch-2']),
    ]);

    await tester.pumpWidget(
      RepositoryProvider<UsersRepository>.value(
        value: repository,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await showMultiUserSelectionDialog(
                      context,
                      initialSelection: const [],
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(repository.lastBranchId, isNull);
    expect(find.text('Otra'), findsOneWidget);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Otra'));
    await tester.pump();
    await tester.tap(find.text('Aplicar (1)'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.map((user) => user.id), contains('user-2'));
  });
}
