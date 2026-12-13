import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/cubits/read_product_in_branch/read_product_in_branch_cubit.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_app_front/widgets/dialogs/product_price_editor_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/basic_search/search_product_in_branch_dialog.dart';
import 'package:kardex_app_front/widgets/dialogs/search_products/basic_search/search_product_in_branch_delegate.dart';

part 'sections/content_section.dart';

class ProductCatalogWeb extends StatelessWidget {
  const ProductCatalogWeb({super.key});

  @override
  Widget build(BuildContext context) {
    return const _RootScaffold();
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final readCubit = context.watch<ReadProductInBranchCubit>();
    final state = readCubit.state;

    if (state is ReadProductInBranchLoading || state is ReadProductInBranchInitial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ReadProductInBranchFailure) {
      return Center(child: Text(state.message));
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(2.0),
        child: Card(
          child: Column(
            children: [
              SizedBox(
                height: 100,
                child: Row(
                  children: [
                    const SizedBox(
                      width: 8,
                    ),
                    Flexible(
                      flex: 2,
                      child: SecondaryMenuButton(
                        onPressed: () async {
                          final useProductVariants =
                              getIt<AppSettingsCubit>().policy.useProductVariants;

                          ProductInDbInBranch? selectedProduct;
                          if (!context.isMobileOrTablet()) {
                            selectedProduct = await showSearchProductInBranchDialog(
                              context,
                              onlyRootProducts: useProductVariants,
                            );
                          } else {
                            selectedProduct = await showSearchProductInBranchDelegate(
                              context,
                              false,
                              onlyRootProducts: useProductVariants,
                            );
                          }

                          if (selectedProduct != null && context.mounted) {
                            if (selectedProduct.isVariantParent && useProductVariants) {
                              final updatedVariants = await showVariantPriceEditor(
                                context,
                                selectedProduct,
                              );
                              if (updatedVariants != null && context.mounted) {
                                final cubit = context.read<ReadProductInBranchCubit>();
                                for (final variant in updatedVariants) {
                                  cubit.markProductAsEdited(variant);
                                }
                              }
                              return;
                            }
                            final newProfile = await showProductPriceEditor(context, selectedProduct);
                            if (newProfile != null && context.mounted) {
                              var updatedProduct = selectedProduct.copyWith(saleProfile: newProfile);
                              if (!selectedProduct.tracksInventory) {
                                try {
                                  updatedProduct = await context.read<ProductsRepository>().getProductInBranchById(
                                    selectedProduct.id,
                                    getIt<AuthCubit>().currentBranchId,
                                  );
                                } catch (_) {}
                              }
                              if (!context.mounted) return;
                              context.read<ReadProductInBranchCubit>().markProductAsEdited(updatedProduct);
                            }
                          }
                        },
                        icon: const Icon(Icons.search),
                        label: const Text("Buscar producto"),
                      ),
                    ),
                    const Spacer(),

                  ],
                ),
              ),

              const Expanded(
                child: _ContentSection(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
