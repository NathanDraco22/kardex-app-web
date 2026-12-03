import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/role_tools.dart';
import 'package:kardex_app_front/widgets/buttons/secondary_menu_button.dart';
import 'package:kardex_app_front/widgets/elements/unit_cost_comparison.dart';
import 'package:kardex_app_front/widgets/title_label.dart';

Future<void> showProductInBranchInfoDialog(
  BuildContext context, {
  required ProductInDbInBranch product,
}) async {
  return await showDialog<void>(
    context: context,
    builder: (context) => ProductInBranchInfoDialog(product: product),
  );
}

class ProductInBranchInfoDialog extends StatelessWidget {
  const ProductInBranchInfoDialog({
    super.key,
    required this.product,
  });

  final ProductInDbInBranch product;

  @override
  Widget build(BuildContext context) {
    final isSeller = RoleTools.isSeller().$1;
    final policy = getIt.isRegistered<AppSettingsCubit>()
        ? getIt<AppSettingsCubit>().policy
        : const AppSettingsPolicy();
    final priceLevels = policy.activePriceLevels;

    Widget buildPriceCopyable(String title, int priceInCents) {
      final priceString = NumberFormatter.convertToMoneyLike(priceInCents);
      return Expanded(
        child: Tooltip(
          message: priceInCents == 0 ? "No se puede copiar" : "Tocar para copiar",
          child: Ink(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(100),
                  blurRadius: 1,
                  spreadRadius: 0.5,
                ),
              ],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: priceInCents == 0
                  ? null
                  : () {
                      final text =
                          "${product.name} \n${product.brandName} - ${product.defaultUnitName} \nPrecio: $priceString";
                      Clipboard.setData(ClipboardData(text: text));
                      ScaffoldMessenger.of(context).clearSnackBars();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Copiado: ${product.name} - $priceString"),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: TitleLabel(
                  title: title,
                  bigTitle: priceString,
                  crossAxisAlignment: CrossAxisAlignment.center,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final priceCards = <Widget>[
      for (final level in priceLevels)
        buildPriceCopyable(
          policy.priceLabelFor(level),
          UnitConversionTool.toDisplayPriceOrCost(
            PriceConditionPolicy.priceForLevel(product.saleProfile, level),
            product.defaultUnitFactor,
            priceUnitFactor: product.priceUnitFactor,
          ),
        ),
    ];
    final priceRows = <Widget>[];
    if (priceCards.length <= 4) {
      priceRows.add(Row(spacing: 8, children: priceCards));
    } else {
      for (var i = 0; i < priceCards.length; i += 3) {
        final end = (i + 3 < priceCards.length) ? i + 3 : priceCards.length;
        final chunk = priceCards.sublist(i, end);
        if (i > 0) priceRows.add(const SizedBox(height: 8));
        priceRows.add(
          Row(
            spacing: 8,
            children: [
              ...chunk,
              for (var j = chunk.length; j < 3; j++)
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      }
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                product.name,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
                textAlign: TextAlign.center,
              ),
              Text(
                product.displayCode,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TitleLabel(
                      title: "Marca",
                      bigTitle: product.brandName,
                      crossAxisAlignment: CrossAxisAlignment.center,
                    ),
                  ),
                  Expanded(
                    child: TitleLabel(
                      title: "Unidad",
                      bigTitle: product.defaultUnitName,
                      crossAxisAlignment: CrossAxisAlignment.center,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Precios
              const Text(
                "Precios de Venta",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ...priceRows,

              if (!isSeller) ...[
                const Divider(height: 24),
                // Costos
                const Text(
                  "Costos",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                UnitCostComparison(
                  items: [
                    UnitCostItem(
                      label: "Promedio",
                      baseCostInCents: product.account.averageCost,
                    ),
                    UnitCostItem(
                      label: "Último",
                      baseCostInCents: product.account.lastCost,
                    ),
                    UnitCostItem(
                      label: "Mayor",
                      baseCostInCents: product.account.maximumCost,
                    ),
                  ],
                  baseUnitName: product.priceUnitName,
                  selectedUnitName: product.defaultUnitName,
                  selectedUnitFactor: product.defaultUnitFactor,
                  priceUnitFactor: product.priceUnitFactor,
                ),
              ],

              const Divider(height: 24),
              const Text(
                "Inventario",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              TitleLabel(
                title: "Existencia Disponible",
                bigTitle: NumberFormatter.formatDisplayStock(
                  product.account.availableStock,
                  product.defaultUnitFactor,
                  selectedUnitName: product.defaultUnitName,
                  standardUnitName: product.defaultUnitName,
                  standardUnitFactor: product.defaultUnitFactor,
                ),
                crossAxisAlignment: CrossAxisAlignment.center,
              ),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: SecondaryMenuButton(
                  onPressed: () => Navigator.pop(context),
                  label: const Text("Cerrar"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
