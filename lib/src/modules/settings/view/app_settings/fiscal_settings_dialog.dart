import 'package:flutter/services.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

/// Muestra el diálogo para configurar el país fiscal, régimen y datos del emisor.
Future<bool?> showFiscalSettingsDialog(
  BuildContext context,
  AppSettingModel settings,
) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _FiscalSettingsDialog(settings: settings),
  );
}

/// Etiqueta legible para cada régimen fiscal soportado.
String fiscalRegimeDisplayLabel(FiscalRegime regime) {
  switch (regime) {
    case FiscalRegime.none:
      return 'Ninguno (Estándar)';
    case FiscalRegime.hondurasSar:
      return 'Honduras (SAR — Autoimpresor / CAI)';
    case FiscalRegime.elSalvadorDte:
      return 'El Salvador (MH — DTE)';
  }
}

class _FiscalSettingsDialog extends StatefulWidget {
  const _FiscalSettingsDialog({required this.settings});

  final AppSettingModel settings;

  @override
  State<_FiscalSettingsDialog> createState() => _FiscalSettingsDialogState();
}

class _FiscalSettingsDialogState extends State<_FiscalSettingsDialog> {
  static final RegExp _rtnPattern = RegExp(r'^\d{14}$');

  late FiscalRegime _selectedRegime;
  late bool _pricesIncludeTax;
  late HondurasEmisorProps _initialHnProps;

  late final TextEditingController _legalNameController;
  late final TextEditingController _commercialNameController;
  late final TextEditingController _rtnController;
  late final TextEditingController _addressController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _lowRangeThresholdController;
  late final TextEditingController _expiringDaysThresholdController;

  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final fiscal = widget.settings.fiscal;
    _selectedRegime = fiscal.enabled ? fiscal.regime : FiscalRegime.none;
    _pricesIncludeTax = fiscal.pricesIncludeTax;
    _initialHnProps = HondurasEmisorProps.fromMap(fiscal.props);

    _legalNameController = TextEditingController(
      text: _initialHnProps.legalName,
    );
    _commercialNameController = TextEditingController(
      text: _initialHnProps.commercialName,
    );
    _rtnController = TextEditingController(text: _initialHnProps.rtn);
    _addressController = TextEditingController(
      text: _initialHnProps.headquartersAddress,
    );
    _emailController = TextEditingController(text: _initialHnProps.email);
    _phoneController = TextEditingController(text: _initialHnProps.phone);
    _lowRangeThresholdController = TextEditingController(
      text: _initialHnProps.lowRangeAlertThreshold.toString(),
    );
    _expiringDaysThresholdController = TextEditingController(
      text: _initialHnProps.expiringDaysAlertThreshold.toString(),
    );
  }

  @override
  void dispose() {
    _legalNameController.dispose();
    _commercialNameController.dispose();
    _rtnController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _lowRangeThresholdController.dispose();
    _expiringDaysThresholdController.dispose();
    super.dispose();
  }

  FiscalCountry _countryFor(FiscalRegime regime) {
    switch (regime) {
      case FiscalRegime.none:
        return FiscalCountry.none;
      case FiscalRegime.hondurasSar:
        return FiscalCountry.hn;
      case FiscalRegime.elSalvadorDte:
        return FiscalCountry.sv;
    }
  }

  Future<void> _save() async {
    final country = _countryFor(_selectedRegime);
    final (
      AppCurrency? currency,
      String? taxName,
      double? taxRate,
      String? taxIdLabel,
    ) = switch (country) {
      FiscalCountry.hn => (AppCurrency.hnl, 'ISV', 15.0, 'RTN'),
      FiscalCountry.sv => (AppCurrency.usd, 'IVA', 13.0, 'NIT'),
      FiscalCountry.none => (null, null, null, null),
    };

    Map<String, dynamic>? props;
    if (_selectedRegime == FiscalRegime.hondurasSar) {
      final legalName = _legalNameController.text.trim();
      final rtn = _rtnController.text.trim();
      final lowRange = int.tryParse(_lowRangeThresholdController.text.trim());
      final expiringDays = int.tryParse(
        _expiringDaysThresholdController.text.trim(),
      );

      if (legalName.isEmpty) {
        setState(() {
          _error = 'Ingresa la razón social o nombre legal del emisor.';
        });
        return;
      }
      if (!_rtnPattern.hasMatch(rtn)) {
        setState(() {
          _error = 'El RTN del emisor debe tener exactamente 14 dígitos.';
        });
        return;
      }
      if (lowRange == null || lowRange < 1) {
        setState(() {
          _error = 'El umbral de rango bajo debe ser un entero mayor o igual a 1.';
        });
        return;
      }
      if (expiringDays == null || expiringDays < 1) {
        setState(() {
          _error =
              'Los días de alerta de vencimiento deben ser un entero mayor o igual a 1.';
        });
        return;
      }

      props = _initialHnProps
          .copyWith(
            legalName: legalName,
            commercialName: _commercialNameController.text.trim(),
            rtn: rtn,
            headquartersAddress: _addressController.text.trim(),
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim(),
            defaultTaxRate: taxRate ?? widget.settings.taxRate,
            lowRangeAlertThreshold: lowRange,
            expiringDaysAlertThreshold: expiringDays,
          )
          .toMap();
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final enabled = _selectedRegime != FiscalRegime.none;
    final success = await getIt<AppSettingsCubit>().updateSettings(
      UpdateAppSetting(
        currency: currency,
        taxName: taxName,
        taxRate: taxRate,
        taxIdLabel: taxIdLabel,
        fiscal: UpdateFiscalSettings(
          enabled: enabled,
          country: country,
          regime: _selectedRegime,
          pricesIncludeTax: _pricesIncludeTax,
          props: props,
        ),
      ),
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _error = 'No se pudo guardar la configuración fiscal.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isHonduras = _selectedRegime == FiscalRegime.hondurasSar;
    final isElSalvador = _selectedRegime == FiscalRegime.elSalvadorDte;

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
              Icons.account_balance_rounded,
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
                  'País Fiscal',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text(
                  'Régimen tributario y datos del emisor',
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
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'País Fiscal',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<FiscalRegime>(
                initialValue: _selectedRegime,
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
                items: FiscalRegime.values
                    .map(
                      (regime) => DropdownMenuItem<FiscalRegime>(
                        value: regime,
                        child: Text(
                          fiscalRegimeDisplayLabel(regime),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _isSaving
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedRegime = value;
                          _error = null;
                        });
                      },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Los precios incluyen impuesto',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  'Si está activo, el sistema desglosa el impuesto desde el precio de venta.',
                  style: TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
                value: _pricesIncludeTax,
                onChanged: _isSaving
                    ? null
                    : (val) => setState(() => _pricesIncludeTax = val),
              ),
              if (isElSalvador) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'El módulo DTE para El Salvador (MH) está en preparación.',
                        style: TextStyle(fontSize: 12.5, color: Colors.black87),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Al guardar se configurará automáticamente la moneda a Dólares (USD), impuesto IVA (13%) y etiqueta NIT.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (isHonduras) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.teal.shade200),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: Colors.teal.shade800,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Al guardar se configurará automáticamente la moneda a Lempiras (HNL), impuesto ISV (15%) y etiqueta RTN.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Datos del Emisor (Honduras SAR)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                _buildField(
                  controller: _legalNameController,
                  label: 'Razón Social / Nombre Legal *',
                  hint: 'Ej. Inversiones del Valle S. de R.L.',
                ),
                const SizedBox(height: 10),
                _buildField(
                  controller: _commercialNameController,
                  label: 'Nombre Comercial',
                  hint: 'Ej. Tienda El Valle',
                ),
                const SizedBox(height: 10),
                _buildField(
                  controller: _rtnController,
                  label: 'RTN del Emisor (14 dígitos) *',
                  hint: '08019000123456',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(14),
                  ],
                ),
                const SizedBox(height: 10),
                _buildField(
                  controller: _addressController,
                  label: 'Dirección Casa Matriz',
                  hint: 'Colonia, calle, ciudad',
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildField(
                        controller: _emailController,
                        label: 'Correo Electrónico',
                        hint: 'facturacion@empresa.hn',
                        keyboardType: TextInputType.emailAddress,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildField(
                        controller: _phoneController,
                        label: 'Teléfono',
                        hint: '2233-4455',
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildField(
                        controller: _lowRangeThresholdController,
                        label: 'Alerta rango bajo (folios)',
                        hint: '50',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildField(
                        controller: _expiringDaysThresholdController,
                        label: 'Alerta vencimiento (días)',
                        hint: '15',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ),
                  ],
                ),
              ],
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
          onPressed: _isSaving ? null : _save,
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? hint,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      enabled: !_isSaving,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      onChanged: (_) {
        if (_error != null) {
          setState(() => _error = null);
        }
      },
    );
  }
}
