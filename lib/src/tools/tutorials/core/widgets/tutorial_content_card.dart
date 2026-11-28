import 'package:material_ui/material_ui.dart';

/// Contenido estándar de un paso de tutorial.
///
/// Se muestra sobre la sombra oscura del overlay, por eso usa texto claro y
/// estilos explícitos: `tutorial_coach_mark` no comparte el tema de la app.
class TutorialContentCard extends StatelessWidget {
  const TutorialContentCard({
    super.key,
    required this.title,
    required this.description,
    this.icon,
    this.maxWidth = 340,
    this.hint = 'Toca para avanzar',
  });

  final String title;
  final String description;
  final IconData? icon;
  final double maxWidth;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                color: Colors.amber.shade200,
                size: 28,
              ),
              const SizedBox(height: 10),
            ],
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFFF8FAFC),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            if (hint != null) ...[
              const SizedBox(height: 14),
              Text(
                hint!,
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
