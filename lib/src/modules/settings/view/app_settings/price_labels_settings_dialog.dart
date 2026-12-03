import 'package:flutter/services.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Muestra el diálogo para personalizar los nombres visuales de los niveles de
/// precio. El guardado es inmediato mediante un `PATCH` parcial de
/// `priceLabels`.
Future<bool?> showPriceLabelsSettingsDialog(
  BuildContext context, {
  required PriceLabelsSettings currentLabels,
  required bool useExtraPrices,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PriceLabelsSettingsDialog(
      currentLabels: currentLabels,
      useExtraPrices: useExtraPrices,
    ),
  );
}

class _PriceLabelsSettingsDialog extends StatefulWidget {
  const _PriceLabelsSettingsDialog({
    required this.currentLabels,
    required this.useExtraPrices,
  });

  final PriceLabelsSettings currentLabels;
  final bool useExtraPrices;

  @override
  State<_PriceLabelsSettingsDialog> createState() =>
      _PriceLabelsSettingsDialogState();
}

class _PriceLabelsSettingsDialogState extends State<_PriceLabelsSettingsDialog> {
  late final List<TextEditingController> _controllers;
  bool _isSaving = false;
  String? _error;

  int get _levelCount => widget.useExtraPrices ? 6 : 4;

  @override
  void initState() {
    super.initState();
    _controllers = List<TextEditingController>.generate(
      6,
      (index) => TextEditingController(
        text: widget.currentLabels.labelFor(index + 1),
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _restoreDefaults() {
    setState(() {
      for (var level = 1; level <= _levelCount; level++) {
        _controllers[level - 1].text = 'Precio $level';
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });

    final current = widget.currentLabels;
    final labels = PriceLabelsSettings(
      price1: PriceLabelsSettings.normalizeValue(_controllers[0].text, 1),
      price2: PriceLabelsSettings.normalizeValue(_controllers[1].text, 2),
      price3: PriceLabelsSettings.normalizeValue(_controllers[2].text, 3),
      price4: PriceLabelsSettings.normalizeValue(_controllers[3].text, 4),
      price5: widget.useExtraPrices
          ? PriceLabelsSettings.normalizeValue(_controllers[4].text, 5)
          : PriceLabelsSettings.normalizeValue(current.price5, 5),
      price6: widget.useExtraPrices
          ? PriceLabelsSettings.normalizeValue(_controllers[5].text, 6)
          : PriceLabelsSettings.normalizeValue(current.price6, 6),
    );

    final success = await getIt<AppSettingsCubit>().updateSettings(
      UpdateAppSetting(priceLabels: labels),
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _error = 'No se pudieron guardar los nombres de los precios.';
      });
    }
  }

  Widget _buildField(int level) {
    return Expanded(
      child: TextField(
        controller: _controllers[level - 1],
        enabled: !_isSaving,
        maxLength: PriceLabelsSettings.maxLength,
        inputFormatters: [
          LengthLimitingTextInputFormatter(PriceLabelsSettings.maxLength),
        ],
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(
          labelText: 'Nivel $level',
          hintText: 'Precio $level',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var level = 1; level <= _levelCount; level += 2) {
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildField(level),
            const SizedBox(width: 12),
            if (level + 1 <= _levelCount)
              _buildField(level + 1)
            else
              const Spacer(),
          ],
        ),
      );
      if (level + 2 <= _levelCount) {
        rows.add(const SizedBox(height: 4));
      }
    }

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
              Icons.local_offer_outlined,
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
                  'Nombre de los Precios',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Etiquetas visuales de hasta 8 caracteres',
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
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.teal.shade100),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Colors.teal.shade700,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Solo cambian cómo se muestran los precios. '
                        'No modifican cálculos ni datos guardados.',
                        style: TextStyle(fontSize: 12.5, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ...rows,
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: _isSaving ? null : _restoreDefaults,
          icon: const Icon(Icons.restore, size: 18),
          label: const Text('Restaurar'),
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
