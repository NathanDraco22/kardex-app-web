import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/input_formatters.dart';
import 'package:kardex_business/kardex_business.dart';

/// Muestra el diálogo para configurar el nombre y el porcentaje del impuesto
/// global (ej. IVA 15%, ISV 15%, ITBMS 7% o personalizado).
Future<bool?> showTaxSettingsDialog(
  BuildContext context, {
  required String currentName,
  required double currentRate,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _TaxSettingsDialog(
      initialName: currentName,
      initialRate: currentRate,
    ),
  );
}

class _TaxSettingsDialog extends StatefulWidget {
  const _TaxSettingsDialog({
    required this.initialName,
    required this.initialRate,
  });

  final String initialName;
  final double initialRate;

  @override
  State<_TaxSettingsDialog> createState() => _TaxSettingsDialogState();
}

class _TaxSettingsDialogState extends State<_TaxSettingsDialog> {
  static const String _customKey = '__custom__';

  late String _selectedKey;
  late final TextEditingController _customNameController;
  late final TextEditingController _rateController;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final normalizedName = AppTaxLabel.normalizeName(widget.initialName);
    final preset = AppTaxLabel.tryFromLabel(normalizedName);
    if (preset != null) {
      _selectedKey = preset.label;
      _customNameController = TextEditingController();
    } else {
      _selectedKey = _customKey;
      _customNameController = TextEditingController(text: normalizedName);
    }

    final normalizedRate = AppTaxLabel.normalizeRate(widget.initialRate);
    _rateController = TextEditingController(
      text: AppTaxLabel.formatRate(normalizedRate),
    );
  }

  @override
  void dispose() {
    _customNameController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  bool get _isCustom => _selectedKey == _customKey;

  String get _effectiveName {
    if (_isCustom) {
      return _customNameController.text.trim();
    }
    return _selectedKey;
  }

  double? get _parsedRate =>
      double.tryParse(_rateController.text.trim().replaceAll(',', '.'));

  bool get _canSave {
    final rate = _parsedRate;
    return !_isSaving &&
        _effectiveName.isNotEmpty &&
        rate != null &&
        rate >= 0 &&
        rate <= 100;
  }

  Future<void> _save() async {
    final name = _effectiveName;
    if (name.isEmpty) {
      setState(() => _error = 'Ingresa un nombre válido (ej. IVA, ISV, ITBMS).');
      return;
    }
    if (name.length > 24) {
      setState(() => _error = 'El nombre no debe superar 24 caracteres.');
      return;
    }

    final rate = _parsedRate;
    if (rate == null || rate < 0 || rate > 100) {
      setState(() => _error = 'El porcentaje debe estar entre 0 y 100.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final success = await getIt<AppSettingsCubit>().updateSettings(
      UpdateAppSetting(
        taxName: name,
        taxRate: rate,
      ),
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _error = 'No se pudo guardar la configuración de impuesto.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewName = _effectiveName.isEmpty ? 'IVA' : _effectiveName;
    final previewRate = AppTaxLabel.formatRate(_parsedRate ?? 15.0);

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
              Icons.percent_rounded,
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
                  'Impuesto',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Define el nombre y porcentaje por defecto',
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal.shade100),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      size: 18,
                      color: Colors.teal.shade700,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Vista previa: $previewName ($previewRate%)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.teal.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Nombre del impuesto',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedKey,
                isExpanded: true,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                items: [
                  ...AppTaxLabel.values.map(
                    (preset) => DropdownMenuItem<String>(
                      value: preset.label,
                      child: Text(
                        '${preset.label}  ·  ${preset.countries}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const DropdownMenuItem<String>(
                    value: _customKey,
                    child: Text('Personalizado...'),
                  ),
                ],
                onChanged: _isSaving
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedKey = value;
                          _error = null;
                        });
                      },
              ),
              if (_isCustom) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _customNameController,
                  enabled: !_isSaving,
                  maxLength: 24,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Nombre personalizado',
                    hintText: 'Ej. IVA, IGV, IVU',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Porcentaje (%)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _rateController,
                enabled: !_isSaving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [DecimalTextInputFormatter()],
                decoration: InputDecoration(
                  hintText: '15',
                  suffixText: '%',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _canSave ? _save : null,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.teal.shade700,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}
