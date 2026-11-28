import 'package:material_ui/material_ui.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

/// Contrato que implementa cada tutorial guiado de una vista.
///
/// La apertura es manual: el tutorial no decide cuándo mostrarse ni guarda
/// estado de "ya visto".
abstract interface class AppTutorial {
  /// Identificador único en snake_case, por ejemplo `home` o `product_list`.
  String get id;

  /// Título legible usado en la etiqueta semántica del tutorial.
  String get title;

  /// Construye los pasos del tutorial.
  ///
  /// Solo deben incluirse objetivos cuyos widgets estén montados. El lanzador
  /// vuelve a filtrar los [TargetFocus] cuya [GlobalKey] no tenga contexto.
  List<TargetFocus> buildTargets(BuildContext context);
}
