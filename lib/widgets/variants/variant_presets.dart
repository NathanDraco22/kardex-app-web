import 'package:kardex_business/kardex_business.dart';

/// Preset reutilizable para rellenar rápidamente uno o dos ejes de variantes.
class VariantAxisPreset {
  const VariantAxisPreset({
    required this.label,
    required this.attributes,
  });

  final String label;
  final List<VariantAttributeDefinition> attributes;
}

/// Catálogo base de presets repetibles (ropa, calzado, colores, sabores, etc.).
const List<VariantAxisPreset> kBuiltInVariantPresets = [
  VariantAxisPreset(
    label: 'Ropa (Talla × Color)',
    attributes: [
      VariantAttributeDefinition(
        name: 'Talla',
        values: ['XS', 'S', 'M', 'L', 'XL'],
      ),
      VariantAttributeDefinition(
        name: 'Color',
        values: ['Negro', 'Blanco', 'Azul', 'Rojo'],
      ),
    ],
  ),
  VariantAxisPreset(
    label: 'Tallas',
    attributes: [
      VariantAttributeDefinition(
        name: 'Talla',
        values: ['XS', 'S', 'M', 'L', 'XL', 'XXL'],
      ),
    ],
  ),
  VariantAxisPreset(
    label: 'Calzado',
    attributes: [
      VariantAttributeDefinition(
        name: 'Talla',
        values: ['36', '37', '38', '39', '40', '41', '42', '43'],
      ),
    ],
  ),
  VariantAxisPreset(
    label: 'Colores',
    attributes: [
      VariantAttributeDefinition(
        name: 'Color',
        values: ['Negro', 'Blanco', 'Rojo', 'Azul', 'Verde', 'Gris'],
      ),
    ],
  ),
  VariantAxisPreset(
    label: 'Sabores',
    attributes: [
      VariantAttributeDefinition(
        name: 'Sabor',
        values: ['Fresa', 'Vainilla', 'Chocolate', 'Limón', 'Naranja'],
      ),
    ],
  ),
  VariantAxisPreset(
    label: 'Tamaño',
    attributes: [
      VariantAttributeDefinition(
        name: 'Tamaño',
        values: ['Pequeño', 'Mediano', 'Grande'],
      ),
    ],
  ),
];
