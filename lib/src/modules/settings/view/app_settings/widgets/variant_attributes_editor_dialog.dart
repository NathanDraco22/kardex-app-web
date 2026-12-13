import 'package:flutter/services.dart';
import 'package:kardex_app_front/widgets/variants/variant_presets.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Muestra el diálogo para gestionar los atributos sugeridos de variantes
/// ([VariantAttributeDefinition]) en la configuración del negocio.
///
/// Devuelve la lista confirmada o `null` si el usuario cancela.
Future<List<VariantAttributeDefinition>?> showVariantAttributesEditorDialog(
  BuildContext context, {
  required List<VariantAttributeDefinition> initialAttributes,
}) {
  return showDialog<List<VariantAttributeDefinition>>(
    context: context,
    barrierDismissible: false,
    builder: (context) => VariantAttributesEditorDialog(
      initialAttributes: initialAttributes,
    ),
  );
}

class VariantAttributesEditorDialog extends StatefulWidget {
  const VariantAttributesEditorDialog({
    super.key,
    required this.initialAttributes,
  });

  final List<VariantAttributeDefinition> initialAttributes;

  @override
  State<VariantAttributesEditorDialog> createState() =>
      _VariantAttributesEditorDialogState();
}

class _VariantAttributesEditorDialogState
    extends State<VariantAttributesEditorDialog> {
  static const int _maxNameLength = 32;

  late final List<VariantAttributeDefinition> _attributes;
  late final TextEditingController _nameController;
  late final TextEditingController _valueController;

  /// `null` cuando no hay edición activa; `-1` cuando se agrega uno nuevo;
  /// `0..n-1` cuando se edita un atributo existente.
  int? _editingIndex;
  List<String> _draftValues = [];
  String? _nameError;
  String? _valueError;

  @override
  void initState() {
    super.initState();
    _attributes = widget.initialAttributes
        .map(
          (a) => VariantAttributeDefinition(
            name: a.name.trim(),
            values: List<String>.from(a.values),
          ),
        )
        .toList();
    _nameController = TextEditingController();
    _valueController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  void _startAdd() {
    setState(() {
      _editingIndex = -1;
      _nameController.clear();
      _valueController.clear();
      _draftValues = [];
      _nameError = null;
      _valueError = null;
    });
  }

  void _startEdit(int index) {
    final attr = _attributes[index];
    setState(() {
      _editingIndex = index;
      _nameController.text = attr.name;
      _valueController.clear();
      _draftValues = List<String>.from(attr.values);
      _nameError = null;
      _valueError = null;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingIndex = null;
      _nameController.clear();
      _valueController.clear();
      _draftValues = [];
      _nameError = null;
      _valueError = null;
    });
  }

  void _deleteAttribute(int index) {
    setState(() {
      _attributes.removeAt(index);
      if (_editingIndex == index) {
        _editingIndex = null;
        _nameController.clear();
        _valueController.clear();
        _draftValues = [];
        _nameError = null;
        _valueError = null;
      } else if (_editingIndex != null && _editingIndex! > index) {
        _editingIndex = _editingIndex! - 1;
      }
    });
  }

  void _addDraftValue() {
    final trimmed = _valueController.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _valueError = 'Ingresa un valor válido.');
      return;
    }

    final lower = trimmed.toLowerCase();
    final isDuplicate = _draftValues.any((v) => v.toLowerCase() == lower);
    if (isDuplicate) {
      setState(() => _valueError = 'Ese valor ya está agregado.');
      return;
    }

    setState(() {
      _draftValues.add(trimmed);
      _valueController.clear();
      _valueError = null;
    });
  }

  void _removeDraftValue(int index) {
    setState(() {
      _draftValues.removeAt(index);
    });
  }

  bool _hasAttributeName(String name) {
    final lower = name.trim().toLowerCase();
    return _attributes.any((a) => a.name.trim().toLowerCase() == lower);
  }

  void _addPresetAttribute(VariantAttributeDefinition attr) {
    if (_hasAttributeName(attr.name)) return;
    setState(() {
      _attributes.add(
        VariantAttributeDefinition(
          name: attr.name.trim(),
          values: List<String>.from(attr.values),
        ),
      );
    });
  }

  void _commitEdit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Ingresa un nombre para el atributo.');
      return;
    }
    if (name.length > _maxNameLength) {
      setState(
        () => _nameError = 'El nombre no debe superar $_maxNameLength caracteres.',
      );
      return;
    }

    final lowerName = name.toLowerCase();
    final isDuplicate = _attributes.asMap().entries.any((entry) {
      if (entry.key == _editingIndex) return false;
      return entry.value.name.trim().toLowerCase() == lowerName;
    });
    if (isDuplicate) {
      setState(() => _nameError = 'Ya existe un atributo con ese nombre.');
      return;
    }

    final definition = VariantAttributeDefinition(
      name: name,
      values: List<String>.unmodifiable(_draftValues),
    );

    setState(() {
      if (_editingIndex == -1) {
        _attributes.add(definition);
      } else if (_editingIndex != null) {
        _attributes[_editingIndex!] = definition;
      }
      _editingIndex = null;
      _nameController.clear();
      _valueController.clear();
      _draftValues = [];
      _nameError = null;
      _valueError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _editingIndex != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.teal.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.tune_rounded,
              color: Colors.teal.shade700,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Atributos sugeridos de variantes',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Define ejes (ej. Talla, Color) y valores sugeridos. No altera productos existentes.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.normal,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_attributes.isEmpty && !isEditing)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: const Text(
                    'No hay atributos configurados. Agrega uno para sugerir ejes y valores al crear variantes.',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
              for (var i = 0; i < _attributes.length; i++) ...[
                _AttributeCard(
                  attribute: _attributes[i],
                  isBeingEdited: _editingIndex == i,
                  onEdit: () => _startEdit(i),
                  onDelete: () => _deleteAttribute(i),
                ),
                const SizedBox(height: 10),
              ],
              if (isEditing) ...[
                _AttributeEditorCard(
                  isNew: _editingIndex == -1,
                  nameController: _nameController,
                  valueController: _valueController,
                  draftValues: _draftValues,
                  nameError: _nameError,
                  valueError: _valueError,
                  maxNameLength: _maxNameLength,
                  onNameChanged: () => setState(() => _nameError = null),
                  onValueChanged: () => setState(() => _valueError = null),
                  onAddValue: _addDraftValue,
                  onRemoveValue: _removeDraftValue,
                  onCancel: _cancelEdit,
                  onCommit: _commitEdit,
                ),
              ] else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _startAdd,
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar atributo'),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Presets rápidos',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final preset in kBuiltInVariantPresets.where(
                      (p) => p.attributes.length == 1,
                    ))
                      Builder(
                        builder: (context) {
                          final attr = preset.attributes.first;
                          final alreadyAdded = _hasAttributeName(attr.name);
                          return ActionChip(
                            avatar: Icon(
                              alreadyAdded ? Icons.check : Icons.add,
                              size: 16,
                            ),
                            label: Text(preset.label),
                            visualDensity: VisualDensity.compact,
                            onPressed: alreadyAdded
                                ? null
                                : () => _addPresetAttribute(attr),
                          );
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: isEditing
              ? null
              : () => Navigator.of(context).pop(
                    List<VariantAttributeDefinition>.unmodifiable(_attributes),
                  ),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _AttributeCard extends StatelessWidget {
  const _AttributeCard({
    required this.attribute,
    required this.isBeingEdited,
    required this.onEdit,
    required this.onDelete,
  });

  final VariantAttributeDefinition attribute;
  final bool isBeingEdited;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isBeingEdited ? Colors.teal.shade50.withValues(alpha: 0.35) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBeingEdited ? Colors.teal.shade300 : Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  attribute.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                attribute.values.isEmpty
                    ? 'Sin valores sugeridos'
                    : '${attribute.values.length} ${attribute.values.length == 1 ? 'valor' : 'valores'}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: 'Editar atributo',
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                tooltip: 'Eliminar atributo',
                color: Colors.red.shade600,
                onPressed: onDelete,
              ),
            ],
          ),
          if (attribute.values.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final value in attribute.values)
                  Chip(
                    label: Text(value),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AttributeEditorCard extends StatelessWidget {
  const _AttributeEditorCard({
    required this.isNew,
    required this.nameController,
    required this.valueController,
    required this.draftValues,
    required this.nameError,
    required this.valueError,
    required this.maxNameLength,
    required this.onNameChanged,
    required this.onValueChanged,
    required this.onAddValue,
    required this.onRemoveValue,
    required this.onCancel,
    required this.onCommit,
  });

  final bool isNew;
  final TextEditingController nameController;
  final TextEditingController valueController;
  final List<String> draftValues;
  final String? nameError;
  final String? valueError;
  final int maxNameLength;
  final VoidCallback onNameChanged;
  final VoidCallback onValueChanged;
  final VoidCallback onAddValue;
  final void Function(int index) onRemoveValue;
  final VoidCallback onCancel;
  final VoidCallback onCommit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isNew ? 'Nuevo atributo' : 'Editar atributo',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.teal.shade800,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: nameController,
            maxLength: maxNameLength,
            inputFormatters: [
              LengthLimitingTextInputFormatter(maxNameLength),
            ],
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => onNameChanged(),
            decoration: InputDecoration(
              labelText: 'Nombre del atributo',
              hintText: 'Ej: Talla, Color, Material',
              errorText: nameError,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: valueController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => onValueChanged(),
                  onSubmitted: (_) => onAddValue(),
                  decoration: InputDecoration(
                    labelText: 'Valor sugerido',
                    hintText: 'Ej: Rojo, M, Algodón',
                    errorText: valueError,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: onAddValue,
                icon: const Icon(Icons.add),
                label: const Text('Agregar valor'),
              ),
            ],
          ),
          if (draftValues.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < draftValues.length; i++)
                  InputChip(
                    label: Text(draftValues[i]),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    onDeleted: () => onRemoveValue(i),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: onCancel,
                child: const Text('Cancelar edición'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onCommit,
                child: Text(isNew ? 'Agregar a la lista' : 'Actualizar atributo'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
