import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/dialogs/multi_user_selection_dialog.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeUsersDataSource implements UsersDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUsersRepository extends UsersRepository {
  _FakeUsersRepository(this.users) : super(_FakeUsersDataSource());

  final List<UserInDbWithRole> users;

  @override
  Future<List<UserInDbWithRole>> getAllActiveUsers({String? branchId}) async {
    return users;
  }
}

UserInDbWithRole _user(String id, String username, String role) {
  return UserInDbWithRole(
    id: id,
    username: username,
    password: 'secret',
    role: role,
    branches: const ['branch-1'],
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
                      branchId: 'branch-1',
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
}
