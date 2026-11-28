import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/tutorials/tutorials.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('HomeTutorialKeys expone una llave por módulo raíz', () {
    final keys = HomeTutorialKeys();

    expect(keys.moduleKeys.length, 10);
    expect(
      keys.moduleKeys.keys,
      containsAll(<String>[
        'clients',
        'suppliers',
        'products',
        'commercial',
        'pendingAccounts',
        'inventory',
        'expenses',
        'finance',
        'advancedTools',
        'settings',
      ]),
    );
  });

  testWidgets('HomeTutorial solo genera pasos para llaves montadas', (tester) async {
    final keys = HomeTutorialKeys();
    late BuildContext context;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return SizedBox(key: keys.moduleKeys['clients']);
          },
        ),
      ),
    );

    final tutorial = HomeTutorial(keys);
    final targets = tutorial.buildTargets(context);

    expect(targets.length, 1);
    expect(targets.single.identify, 'Clientes');
  });

  testWidgets('HomeTutorial no genera pasos sin llaves montadas', (tester) async {
    final keys = HomeTutorialKeys();
    late BuildContext context;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final tutorial = HomeTutorial(keys);
    expect(tutorial.buildTargets(context), isEmpty);
  });
}
