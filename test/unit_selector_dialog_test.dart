import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/unit_selection_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/unit_selector_field.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class _FakeUnitsRepository extends Fake implements UnitsRepository {
  _FakeUnitsRepository(this._fakeUnits);

  final List<UnitInDb> _fakeUnits;

  @override
  List<UnitInDb> get units => _fakeUnits;

  @override
  Future<List<UnitInDb>> getAllUnits() async => _fakeUnits;
}

UnitInDb _buildUnit(String id, String name) {
  return UnitInDb(
    id: id,
    name: name,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  final sampleUnits = [
    _buildUnit('1', 'Unidad'),
    _buildUnit('2', 'Caja'),
    _buildUnit('3', 'Kilogramo'),
  ];

  Widget wrapWithRepo(Widget child, UnitsRepository repo) {
    return RepositoryProvider<UnitsRepository>.value(
      value: repo,
      child: MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
  }

  group('UnitSelectionDialog & UnitSelectorField', () {
    testWidgets('shows units without create button or empty option', (tester) async {
      final repo = _FakeUnitsRepository(sampleUnits);

      await tester.pumpWidget(
        wrapWithRepo(
          const UnitSelectionDialog(selectedUnitName: 'Caja'),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Buscar Unidad de Medida'), findsOneWidget);
      expect(find.text('Unidad'), findsOneWidget);
      expect(find.text('Caja'), findsOneWidget);
      expect(find.text('Kilogramo'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.textContaining('Crear'), findsNothing);
      expect(find.textContaining('Agregar'), findsNothing);
      expect(find.textContaining('Sin unidad'), findsNothing);
    });

    testWidgets('filters units locally by search query', (tester) async {
      final repo = _FakeUnitsRepository(sampleUnits);

      await tester.pumpWidget(
        wrapWithRepo(
          const UnitSelectionDialog(),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'kilo');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text('Kilogramo'), findsOneWidget);
      expect(find.text('Unidad'), findsNothing);
      expect(find.text('Caja'), findsNothing);
    });

    testWidgets('UnitSelectorField updates external controller and calls onChanged', (tester) async {
      final repo = _FakeUnitsRepository(sampleUnits);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? changedValue;

      await tester.pumpWidget(
        wrapWithRepo(
          UnitSelectorField(
            controller: controller,
            onChanged: (value) => changedValue = value,
          ),
          repo,
        ),
      );

      await tester.tap(find.byType(TextFormField));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Caja'));
      await tester.pumpAndSettle();

      expect(controller.text, 'Caja');
      expect(changedValue, 'Caja');
    });

    testWidgets('UnitSelectorField validates required unit', (tester) async {
      final repo = _FakeUnitsRepository(sampleUnits);
      final formKey = GlobalKey<FormState>();
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        wrapWithRepo(
          Form(
            key: formKey,
            child: UnitSelectorField(
              controller: controller,
              onChanged: (_) {},
              validator: (value) {
                if ((value ?? '').trim().isEmpty) {
                  return 'Campo requerido';
                }
                return null;
              },
            ),
          ),
          repo,
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Campo requerido'), findsOneWidget);
    });
  });
}
