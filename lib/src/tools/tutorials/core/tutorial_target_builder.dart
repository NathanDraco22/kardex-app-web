import 'package:material_ui/material_ui.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import 'widgets/tutorial_content_card.dart';

/// Construye un paso estándar del tutorial si el widget objetivo está montado.
///
/// Devuelve `null` cuando la [key] no tiene contexto, lo que permite que un
/// mismo tutorial se adapte a móvil, tablet y escritorio sin duplicar clases.
TargetFocus? buildTutorialTarget({
  required GlobalKey key,
  required String title,
  required String description,
  ContentAlign align = ContentAlign.bottom,
  ShapeLightFocus shape = ShapeLightFocus.RRect,
  double radius = 14,
  double paddingFocus = 8,
  IconData? icon,
  String? hint = 'Toca para avanzar',
  bool enableOverlayTab = true,
  bool enableTargetTab = true,
}) {
  if (key.currentContext?.mounted != true) {
    return null;
  }

  return TargetFocus(
    identify: title,
    keyTarget: key,
    shape: shape,
    radius: radius,
    paddingFocus: paddingFocus,
    enableOverlayTab: enableOverlayTab,
    enableTargetTab: enableTargetTab,
    contents: [
      TargetContent(
        align: align,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: IgnorePointer(
          child: TutorialContentCard(
            title: title,
            description: description,
            icon: icon,
            hint: hint,
          ),
        ),
      ),
    ],
  );
}

/// Desplaza el objetivo para que quede visible antes de enfocarlo.
///
/// Úsalo como `beforeFocus` del lanzador cuando el tutorial recorre listas o
/// grillas. Busca el primer scrollable ancestro que realmente pueda moverse;
/// así funciona también cuando el objetivo está dentro de una grilla
/// `shrinkWrap` que no scrollea por sí misma.
Future<void> scrollTutorialTargetIntoView(
  TargetFocus target, {
  double alignment = 0.5,
  ScrollPositionAlignmentPolicy alignmentPolicy = ScrollPositionAlignmentPolicy.explicit,
}) async {
  final context = target.keyTarget?.currentContext;
  if (context == null || !context.mounted) {
    return;
  }

  final renderObject = context.findRenderObject();
  if (renderObject == null) {
    return;
  }

  final scrollable = _findScrollableAncestor(context);
  if (scrollable == null) {
    return;
  }

  await scrollable.position.ensureVisible(
    renderObject,
    alignment: alignment,
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
    alignmentPolicy: alignmentPolicy,
  );
}

ScrollableState? _findScrollableAncestor(BuildContext context) {
  ScrollableState? result;

  context.visitAncestorElements((element) {
    if (element is StatefulElement) {
      final state = element.state;
      if (state is ScrollableState && state.position.hasContentDimensions && state.position.maxScrollExtent > 0) {
        result = state;
        return false;
      }
    }
    return true;
  });

  return result;
}
