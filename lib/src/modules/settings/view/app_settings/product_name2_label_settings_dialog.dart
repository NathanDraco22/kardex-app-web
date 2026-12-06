import 'package:flutter/services.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Muestra el diálogo para configurar la etiqueta visual del campo `name2`
/// (segundo nombre / nombre alternativo) en los formularios de producto.
///
/// El guardado es inmediato mediante un `PATCH` parcial de `productName2Label`.
Future<bool?> showProductName2LabelSettingsDialog(
  BuildContext context, {
  required String currentLabel,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _ProductName2LabelSettingsDialog(
      currentLabel: currentLabel,
    ),
  );
}

class _ProductName2LabelSettingsDialog extends StatefulWidget {
  const _ProductName2LabelSettingsDialog({
    required this.currentLabel,
  });

  final String currentLabel;

  @override
  State<_ProductName2LabelSettingsDialog> createState() =>
      _ProductName2LabelSettingsDialogState();
}

class _ProductName2LabelSettingsDialogState
    extends State<_ProductName2LabelSettingsDialog> {
  static const int _maxLength = 16;
  static const String _defaultLabel = 'Nombre 2';

  late final TextEditingController _controller;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: AppSettingModel.normalizeProductName2Label(widget.currentLabel),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _restoreDefault() {
    setState(() {
      _controller.text = _defaultLabel;
      _error = null;
    });
  }

  Future<void> _save() async {
    final label = _controller.text.trim();
    if (label.isEmpty) {
      setState(() => _error = 'Ingresa un nombre para el campo.');
      return;
    }
    if (label.length > _maxLength) {
      setState(() => _error = 'El nombre no debe superar 16 caracteres.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final success = await getIt<AppSettingsCubit>().updateSettings(
      UpdateAppSetting(productName2Label: label),
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _error = 'No se pudo guardar el nombre del campo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
              Icons.label_outline,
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
                  'Nombre del campo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Personaliza cómo se muestra el segundo nombre',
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
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _controller,
                enabled: !_isSaving,
                maxLength: _maxLength,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(_maxLength),
                ],
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  labelText: 'Nombre del campo',
                  hintText: 'Ej: Nombre Químico, Nombre Genérico, Nombre 2',
                  helperText: 'Máximo 16 caracteres',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal.shade100),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: Colors.teal.shade700,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Solo cambia cómo se muestra el campo en los formularios de producto. No modifica datos, búsquedas ni documentos.',
                        style: TextStyle(fontSize: 12.5, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12.5),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : _restoreDefault,
          child: const Text('Restaurar'),
        ),
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _isSaving ? null : _save,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(_isSaving ? 'Guardando...' : 'Guardar'),
        ),
      ],
    );
  }
}
