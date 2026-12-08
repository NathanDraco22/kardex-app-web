import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeBranchesRepository extends Fake implements BranchesRepository {
  _FakeBranchesRepository(this._items);

  final List<BranchInDb> _items;

  @override
  List<BranchInDb> get branches => _items;

  @override
  Future<List<BranchInDb>> getAllBranches() async => _items;
}

BranchInDb _makeBranch({
  required String id,
  required String name,
  bool isCommerce = true,
}) {
  return BranchInDb.fromJson({
    'id': id,
    'name': name,
    'idCard': '000',
    'address': 'Dir $name',
    'email': 'b@test.com',
    'phone': '0000',
    'isCommerce': isCommerce,
    'createdAt': 1000,
    'updatedAt': 1000,
  });
}

void main() {
  testWidgets(
    'MultiBranchFilterDialog filtra comercios y devuelve selección múltiple',
    (tester) async {
      final branches = [
        _makeBranch(id: 'b1', name: 'Sucursal Norte'),
        _makeBranch(id: 'b2', name: 'Sucursal Sur'),
        _makeBranch(id: 'b3', name: 'Bodega Central', isCommerce: false),
      ];
      final repo = _FakeBranchesRepository(branches);
      List<BranchInDb> selected = const [];

      await tester.pumpWidget(
        RepositoryProvider<BranchesRepository>.value(
          value: repo,
          child: MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return MultiBranchSelectorButton(
                    selectedBranches: selected,
                    onSelectionChanged: (value) {
                      setState(() {
                        selected = value;
                      });
                    },
                  );
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('Todas las sucursales'), findsOneWidget);

      await tester.tap(find.text('Todas las sucursales'));
      await tester.pumpAndSettle();

      // Solo comercios deben aparecer
      expect(find.text('Sucursal Norte'), findsOneWidget);
      expect(find.text('Sucursal Sur'), findsOneWidget);
      expect(find.text('Bodega Central'), findsNothing);

      // Seleccionar ambas sucursales
      await tester.tap(find.text('Sucursal Norte'));
      await tester.tap(find.text('Sucursal Sur'));
      await tester.pumpAndSettle();

      expect(find.text('Aplicar (2)'), findsOneWidget);
      await tester.tap(find.text('Aplicar (2)'));
      await tester.pumpAndSettle();

      expect(selected.map((e) => e.id).toList(), ['b1', 'b2']);
      expect(find.text('Sucursales (2)'), findsOneWidget);
    },
  );
}
