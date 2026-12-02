import 'package:material_ui/material_ui.dart';

/// Badge compacto que distingue las compras aprobadas dentro del historial
/// de entradas por producto.
class EntrySourceBadge extends StatelessWidget {
  const EntrySourceBadge({super.key, required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    if (source != 'purchase') return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.indigo.shade50,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.indigo.shade200),
      ),
      child: Text(
        'Compra',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: Colors.indigo.shade800,
        ),
      ),
    );
  }
}
