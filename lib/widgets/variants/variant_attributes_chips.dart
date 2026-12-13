import 'package:material_ui/material_ui.dart';

/// Chips compactos para mostrar los atributos de una variante
/// (por ejemplo: `Talla: M`, `Color: Azul`).
class VariantAttributesChips extends StatelessWidget {
  const VariantAttributesChips({
    super.key,
    required this.attributes,
    this.axisOrder = const [],
    this.compact = true,
  });

  final Map<String, String> attributes;
  final List<String> axisOrder;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (attributes.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final orderedEntries = _orderedEntries();

    return Wrap(
      spacing: compact ? 4 : 6,
      runSpacing: compact ? 4 : 6,
      children: [
        for (final entry in orderedEntries)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 8,
              vertical: compact ? 2 : 4,
            ),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Text(
              '${entry.key}: ${entry.value}',
              style: TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ),
      ],
    );
  }

  List<MapEntry<String, String>> _orderedEntries() {
    if (axisOrder.isEmpty) return attributes.entries.toList();
    final result = <MapEntry<String, String>>[];
    final usedLower = <String>{};
    final byLower = {
      for (final entry in attributes.entries)
        entry.key.trim().toLowerCase(): entry,
    };
    for (final axis in axisOrder) {
      final key = axis.trim().toLowerCase();
      final match = byLower[key];
      if (match != null) {
        result.add(MapEntry(axis.trim(), match.value));
        usedLower.add(key);
      }
    }
    for (final entry in attributes.entries) {
      final key = entry.key.trim().toLowerCase();
      if (!usedLower.contains(key)) {
        result.add(entry);
      }
    }
    return result;
  }
}
