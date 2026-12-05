import 'package:kardex_app_front/widgets/dialogs/selectors/unit_selection_dialog.dart';
import 'package:kardex_app_front/widgets/title_texfield.dart';
import 'package:material_ui/material_ui.dart';

class UnitSelectorField extends StatefulWidget {
  const UnitSelectorField({
    super.key,
    this.controller,
    this.initialUnitName,
    required this.onChanged,
    this.validator,
    this.title = "Unidad de Medida*",
    this.hintText = "Seleccionar unidad",
  });

  final TextEditingController? controller;
  final String? initialUnitName;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String>? validator;
  final String title;
  final String hintText;

  @override
  State<UnitSelectorField> createState() => _UnitSelectorFieldState();
}

class _UnitSelectorFieldState extends State<UnitSelectorField> {
  TextEditingController? _internalController;

  TextEditingController get _effectiveController => widget.controller ?? _internalController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = TextEditingController(text: widget.initialUnitName);
    }
  }

  @override
  void didUpdateWidget(covariant UnitSelectorField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (widget.controller == null) {
        _internalController = TextEditingController(
          text: oldWidget.controller?.text ?? widget.initialUnitName,
        );
      } else {
        _internalController?.dispose();
        _internalController = null;
      }
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  Future<void> _openSelector() async {
    final currentName = _effectiveController.text.trim();
    final selection = await showUnitSelectionDialog(
      context,
      selectedUnitName: currentName.isEmpty ? null : currentName,
    );

    if (!mounted || selection == null) return;

    final unitName = selection.unit.name;
    setState(() {
      _effectiveController.text = unitName;
    });
    widget.onChanged(unitName);
  }

  @override
  Widget build(BuildContext context) {
    return TitleTextField(
      title: widget.title,
      controller: _effectiveController,
      readOnly: true,
      onTap: _openSelector,
      validator: widget.validator,
      decoration: InputDecoration(
        hintText: widget.hintText,
        suffixIcon: const Icon(Icons.arrow_drop_down),
      ),
    );
  }
}
