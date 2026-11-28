import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import '../app_tutorial.dart';
import '../tutorial_launcher.dart';

/// Botón de ayuda que abre un tutorial guiado de forma manual.
class TutorialHelpButton extends StatelessWidget {
  const TutorialHelpButton({
    super.key,
    required this.tutorial,
    this.tooltip = 'Ver tutorial',
    this.icon = Icons.school_outlined,
    this.beforeFocus,
  });

  final AppTutorial tutorial;
  final String tooltip;
  final IconData icon;
  final FutureOr<void> Function(TargetFocus)? beforeFocus;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      onPressed: () => TutorialLauncher.show(
        context,
        tutorial,
        beforeFocus: beforeFocus,
      ),
    );
  }
}
