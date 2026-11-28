import 'package:flutter_test/flutter_test.dart';
import 'package:kardex_app_front/src/tools/tutorials/tutorials.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

class _FakeTutorial implements AppTutorial {
  _FakeTutorial(this.key);

  final GlobalKey key;

  @override
  String get id => 'fake';

  @override
  String get title => 'Tutorial de prueba';

  @override
  List<TargetFocus> buildTargets(BuildContext context) {
    return [
      buildTutorialTarget(
        key: key,
        title: 'Título del tutorial',
        description: 'Descripción del tutorial',
      ),
    ].whereType<TargetFocus>().toList();
  }
}

void main() {
  tearDown(TutorialLauncher.reset);

  group('buildTutorialTarget', () {
    test('devuelve null cuando la llave no está montada', () {
      final key = GlobalKey();

      final target = buildTutorialTarget(
        key: key,
        title: 'Título',
        description: 'Descripción',
      );

      expect(target, isNull);
    });

    testWidgets('construye el paso cuando la llave está montada', (tester) async {
      final key = GlobalKey();

      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(key: key),
        ),
      );

      final target = buildTutorialTarget(
        key: key,
        title: 'Título',
        description: 'Descripción',
      );

      expect(target, isNotNull);
      expect(target!.contents, isNotEmpty);
    });
  });

  testWidgets('TutorialLauncher no abre nada sin objetivos montados', (tester) async {
    final key = GlobalKey();
    late BuildContext screenContext;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            screenContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final coachMark = TutorialLauncher.show(
      screenContext,
      _FakeTutorial(key),
      pulseEnable: false,
      disableBackButton: false,
    );

    expect(coachMark, isNull);
    await tester.pump();
    expect(find.text('Saltar'), findsNothing);
  });

  testWidgets('TutorialLauncher abre y cierra el tutorial', (tester) async {
    final key = GlobalKey();
    TutorialCoachMark? coachMark;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return Center(
                child: ElevatedButton(
                  key: key,
                  onPressed: () {
                    coachMark = TutorialLauncher.show(
                      context,
                      _FakeTutorial(key),
                      pulseEnable: false,
                      disableBackButton: false,
                    );
                  },
                  child: const Text('Abrir tutorial'),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir tutorial'));
    // Procesa la inserción del overlay, la animación de foco y la opacidad
    // del contenido del tutorial.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(coachMark, isNotNull);
    expect(find.text('Título del tutorial'), findsOneWidget);
    expect(find.text('Descripción del tutorial'), findsOneWidget);
    expect(find.text('Saltar'), findsOneWidget);

    await tester.tap(find.text('Saltar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Título del tutorial'), findsNothing);
  });

  testWidgets('scrollTutorialTargetIntoView desplaza el objetivo', (tester) async {
    final key = GlobalKey();
    final controller = ScrollController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            controller: controller,
            scrollCacheExtent: const ScrollCacheExtent.pixels(5000),
            children: [
              const SizedBox(height: 1200),
              SizedBox(
                key: key,
                height: 80,
                child: const Text('Objetivo'),
              ),
              const SizedBox(height: 1200),
            ],
          ),
        ),
      ),
    );

    final target = buildTutorialTarget(
      key: key,
      title: 'Objetivo',
      description: 'Descripción',
    );
    expect(target, isNotNull);

    final scrollFuture = scrollTutorialTargetIntoView(target!);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await scrollFuture;

    expect(controller.offset, greaterThan(0));
  });
}
