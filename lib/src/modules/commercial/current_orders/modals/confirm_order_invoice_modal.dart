import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/widgets/custom_slider.dart';

Future<bool?> showConfirmOrderInvoiceModal(
  BuildContext context,
  OrderInDb order,
) async {
  bool? result;
  result = await showModalBottomSheet(
    context: context,
    scrollControlDisabledMaxHeightRatio: 0.4,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    builder: (context) {
      final policy = getIt.isRegistered<AppSettingsCubit>()
          ? getIt<AppSettingsCubit>().policy
          : const AppSettingsPolicy();
      final invoiceTotal =
          (policy.fiscalPolicy.regime == FiscalRegime.hondurasSar &&
                  !policy.fiscalPolicy.pricesIncludeTax)
              ? const HondurasSarTaxPolicy(
                  pricesIncludeTax: false,
                ).projectTotalCents(
                  order.saleItems,
                  invoiceDiscount: order.invoiceDiscount,
                )
              : InvoiceRounding.projectedInvoiceTotal(
                  fallbackTotal: order.total,
                  items: order.saleItems,
                  discountType: order.discountType,
                  discountValue: order.discountValue,
                );
      final totalFormatted = NumberFormatter.convertToMoneyLike(invoiceTotal);
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    order.clientInfo.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  Text(
                    "Total a Facturar: $totalFormatted",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Builder(
                      builder: (context) {
                        final (label, icon, color) = switch (order.paymentType) {
                          PaymentType.cash => ('CONTADO', Icons.payments_outlined, Colors.green),
                          PaymentType.card => ('TARJETA', Icons.credit_card_outlined, Colors.teal),
                          PaymentType.transfer => ('TRANSFERENCIA', Icons.account_balance_outlined, Colors.blue),
                          PaymentType.check => ('CHEQUE', Icons.receipt_long_outlined, Colors.amber),
                          PaymentType.other => ('OTRO', Icons.payments_outlined, Colors.blueGrey),
                          PaymentType.credit => ('CRÉDITO', Icons.credit_score_outlined, Colors.indigo),
                          PaymentType.mixed => ('COMBINADO', Icons.call_split_rounded, Colors.deepPurple),
                        };
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: color.shade300,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 16,
                                color: color.shade800,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Condición: $label",
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: color.shade800,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.amber.shade900,
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(border: Border.all(color: Colors.amber.shade900)),
                          child: Text(
                            "Se va a FACTURAR la orden, esta acción no se puede deshacer",
                            style: TextStyle(color: Colors.amber.shade900),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  CustomSlider(
                    hintText: "Desliza para Facturar",
                    hintIcon: Icons.save_alt,
                    sliderColor: Colors.teal.shade300,
                    sliderText: "Facturar",
                    onSubmit: () {
                      context.pop(true);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  return result;
}
