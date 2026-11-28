import 'dart:async';

import 'package:kardex_app_front/config/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import 'app_tutorial.dart';

/// Punto único para abrir los tutoriales guiados de la aplicación.
///
/// No hay auto-show ni persistencia: cada llamada abre el tutorial desde el
/// primer paso disponible.
abstract final class TutorialLauncher {
  static TutorialCoachMark? _active;

  /// Abre [tutorial] sobre la pantalla actual.
  ///
  /// Devuelve el controlador para poder navegar los pasos programáticamente,
  /// o `null` si no hay ningún objetivo montado.
  static TutorialCoachMark? show(
    BuildContext context,
    AppTutorial tutorial, {
    bool rootOverlay = true,
    bool pulseEnable = true,
    bool disableBackButton = true,
    FutureOr<void> Function(TargetFocus)? beforeFocus,
    VoidCallback? onFinish,
    VoidCallback? onSkip,
  }) {
    if (!context.mounted) {
      return null;
    }
    if (_active?.isShowing == true) {
      return _active;
    }
    _active = null;

    final targets = tutorial
        .buildTargets(context)
        .where((target) => target.keyTarget?.currentContext?.mounted ?? false)
        .toList(growable: false);

    if (targets.isEmpty) {
      return null;
    }

    final coachMark = TutorialCoachMark(
      targets: targets,
      beforeFocus: beforeFocus,
      colorShadow: ColourPalette.primary,
      opacityShadow: 0.88,
      paddingFocus: 8,
      focusAnimationDuration: const Duration(milliseconds: 350),
      unFocusAnimationDuration: const Duration(milliseconds: 250),
      pulseAnimationDuration: const Duration(milliseconds: 900),
      pulseEnable: pulseEnable,
      textSkip: 'Saltar',
      textStyleSkip: TextStyle(
        color: Colors.amber.shade200,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      alignSkip: Alignment.bottomRight,
      showSkipInLastTarget: true,
      useSafeArea: true,
      disableBackButton: disableBackButton,
      backgroundSemanticLabel: 'Tutorial: ${tutorial.title}',
      onFinish: () {
        _active = null;
        onFinish?.call();
      },
      onSkip: () {
        _active = null;
        onSkip?.call();
        return true;
      },
    );

    _active = coachMark;
    coachMark.show(context: context, rootOverlay: rootOverlay);
    return coachMark;
  }

  /// Cierra el tutorial activo, si existe.
  @visibleForTesting
  static void reset() {
    _active?.removeOverlayEntry();
    _active = null;
  }
}
