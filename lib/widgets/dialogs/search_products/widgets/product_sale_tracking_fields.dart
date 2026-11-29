import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/input_formatter/input_formatter.dart';
import 'package:kardex_app_front/widgets/dialogs/models/commercial_product_result.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Campos opcionales de captura en venta/facturación (Vencimiento MM/yy, Lote
/// e Identificador Único) controlados por `AppSettingsPolicy`.
class ProductSaleTrackingFields extends StatefulWidget {
  const ProductSaleTrackingFields({
    super.key,
    required this.result,
    this.onChanged,
  });

  final CommercialProductResult result;
  final VoidCallback? onChanged;

  @override
  State<ProductSaleTrackingFields> createState() =>
      _ProductSaleTrackingFieldsState();
}

class _ProductSaleTrackingFieldsState
    extends State<ProductSaleTrackingFields> {
  static final RegExp _mmYyRegex = RegExp(r'^(0[1-9]|1[0-2])\/\d{2}$');

  late final TextEditingController _uniqueIdController;

  CommercialProductResult get result => widget.result;

  @override
  void initState() {
    super.initState();
    _uniqueIdController = TextEditingController(text: result.uniqueId);
  }

  @override
  void dispose() {
    _uniqueIdController.dispose();
    super.dispose();
  }

  void _forceBaseUnit() {
    result.selectedUnitIndex = 0;
    result.conversionFactor = 1;
    result.selectedUnitName = result.product.unitName;
    result.quantity = 1;
    widget.onChanged?.call();
  }

  void _clearUniqueId() {
    result.uniqueId = '';
    _uniqueIdController.clear();
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final policy = context.watch<AppSettingsCubit>().policy;
    final showExpirationAndBatch = policy.shouldCaptureExpirationAndBatch(
      result.product,
    );
    final showUniqueId = policy.shouldCaptureUniqueId(result.product);

    if (!showExpirationAndBatch && !showUniqueId) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (showExpirationAndBatch)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: TitleTextField(
                    title: 'Fecha de Vencimiento',
                    decoration: const InputDecoration(hintText: 'MM/AA'),
                    initialValue: result.expirationDate,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: false,
                    ),
                    inputFormatters: [MonthYearInputFormatter()],
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) return null;
                      if (!_mmYyRegex.hasMatch(trimmed)) {
                        return 'Formato MM/AA';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      result.expirationDate = value.trim();
                    },
                  ),
                ),
                Expanded(
                  child: TitleTextField(
                    title: 'Lote',
                    decoration: const InputDecoration(hintText: 'Opcional'),
                    initialValue: result.batchCode,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(64),
                    ],
                    onChanged: (value) {
                      result.batchCode = value.trim();
                    },
                  ),
                ),
              ],
            ),
          if (showUniqueId) ...[
            TitleTextField(
              title: policy.saleUniqueIdLabel,
              decoration: const InputDecoration(
                hintText: 'Opcional',
                helperText: 'Con UID, la cantidad se fija en 1 unidad base.',
              ),
              controller: _uniqueIdController,
              inputFormatters: [
                LengthLimitingTextInputFormatter(64),
              ],
              onChanged: (value) {
                result.uniqueId = value.trim();
                widget.onChanged?.call();
              },
            ),
            if (result.uniqueId.trim().isNotEmpty &&
                (result.baseQuantity != 1 ||
                    result.selectedUnitIndex != 0 ||
                    result.conversionFactor != 1))
              _UniqueIdUnitWarning(
                baseUnitName: result.product.unitName,
                onForceBaseUnit:
                    result.product.showBasicUnit || result.product.extraUnits.isEmpty
                        ? _forceBaseUnit
                        : null,
                onClearUniqueId: _clearUniqueId,
              ),
          ],
        ],
      ),
    );
  }
}

class _UniqueIdUnitWarning extends StatelessWidget {
  const _UniqueIdUnitWarning({
    required this.baseUnitName,
    this.onForceBaseUnit,
    required this.onClearUniqueId,
  });

  final String baseUnitName;
  final VoidCallback? onForceBaseUnit;
  final VoidCallback onClearUniqueId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Con UID solo se permite 1 unidad base "
            "($baseUnitName) y sin bonificación.",
            style: TextStyle(
              fontSize: 12,
              color: Colors.orange.shade900,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (onForceBaseUnit != null)
                TextButton(
                  onPressed: onForceBaseUnit,
                  child: const Text("Usar 1 unidad base"),
                ),
              TextButton(
                onPressed: onClearUniqueId,
                child: const Text("Quitar UID"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
