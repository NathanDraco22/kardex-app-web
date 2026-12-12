import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/settings/view/branches/cubit/read_branch_cubit.dart';
import 'package:kardex_app_front/src/modules/settings/view/branches/cubit/write_branch_cubit.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_app_front/widgets/pick_img_widget.dart';
import 'package:latlong2/latlong.dart';

Future<BranchInDb?> showCreateBranchPriceDialog(
  BuildContext context, {
  BranchInDb? branch,
  required bool canChangeCommerce,
}) async {
  final writeCubit = context.read<WriteBranchCubit>();
  final readCubit = context.read<ReadBranchCubit>();

  return Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) {
        return MultiBlocProvider(
          providers: [
            BlocProvider.value(value: writeCubit),
            BlocProvider.value(value: readCubit),
          ],
          child: CreateProductPriceDialog(
            branch: branch,
            canChangeCommerce: canChangeCommerce,
          ),
        );
      },
    ),
  );
}

class CreateProductPriceDialog extends StatefulWidget {
  const CreateProductPriceDialog({
    super.key,
    this.branch,
    required this.canChangeCommerce,
  });

  final BranchInDb? branch;

  /// Solo el usuario root puede alternar el carácter comercial.
  final bool canChangeCommerce;

  @override
  State<CreateProductPriceDialog> createState() => _CreateProductPriceDialogState();
}

class _CreateProductPriceDialogState extends State<CreateProductPriceDialog> {
  final formKey = GlobalKey<FormState>();

  XFile? _imageFile;

  final creationMap = <String, dynamic>{};
  bool _isCommerce = true;

  @override
  void initState() {
    super.initState();
    creationMap['coordinates'] = widget.branch?.coordinates;
    _isCommerce = widget.branch?.isCommerce ?? true;
    creationMap['isCommerce'] = _isCommerce;
  }

  @override
  Widget build(BuildContext context) {
    final currenBranch = widget.branch;

    ImageProvider? currentImageProvider;
    if (currenBranch?.imageUrl != null && currenBranch!.imageUrl!.isNotEmpty) {
      currentImageProvider = CachedNetworkImageProvider(
        currenBranch.imageUrl!,
        cacheManager: AppImageCacheManager.instance,
      );
    } else if (currenBranch?.image != null && currenBranch!.image!.isNotEmpty) {
      currentImageProvider = MemoryImage(currenBranch.image!);
    }
    return BlocListener<WriteBranchCubit, WriteBranchState>(
      listener: (context, state) {
        if (state is WriteBranchInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
        }

        if (state is WriteBranchSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          context.pop(state.branch);
        }

        if (state is WriteBranchError) {
          LoadingDialogManager.closeLoadingDialog(context);
          DialogManager.showInfoDialog(context, state.error);
        }
      },
      child: Form(
        key: formKey,
        child: Scaffold(
          appBar: AppBar(
            title: const Text(
              "Rama/Sucursal",
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      PickImgWidget(
                        initialImage: currentImageProvider,
                        onImageSelected: (image) {
                          _imageFile = image;
                        },
                      ),

                      const SizedBox(height: 12),

                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            TitleTextField(
                              title: "Nombre de Rama/Sucursal*",
                              textCapitalization: TextCapitalization.words,
                              initialValue: currenBranch?.name,
                              onEditingComplete: () => FocusScope.of(context).nextFocus(),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Campo requerido';
                                creationMap['name'] = value.trim();
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TitleTextField(
                              title: "Número ${BaseBranch.activeTaxIdLabel}/Cédula",
                              initialValue: currenBranch?.idCard,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.next,
                              validator: (value) {
                                if (value == null) return null;
                                creationMap['idCard'] = value.trim();
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),

                            TitleTextField(
                              title: "Direccion",
                              initialValue: currenBranch?.address,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.sentences,
                              validator: (value) {
                                if (value == null) return null;
                                creationMap['address'] = value.trim();
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),

                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: TitleTextField(
                                    title: "Telefono",
                                    initialValue: currenBranch?.phone,
                                    textInputAction: TextInputAction.next,
                                    textCapitalization: TextCapitalization.sentences,
                                    validator: (value) {
                                      if (value == null) return null;
                                      creationMap['phone'] = value.trim();
                                      return null;
                                    },
                                  ),
                                ),
                                SecondaryMenuButton(
                                  label: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Text("Coordenadas"),
                                      Builder(
                                        builder: (context) {
                                          final coordinates = creationMap['coordinates'] as Coordinates?;
                                          String text = "-----";

                                          if (coordinates != null) {
                                            text = "Ver coordenadas";
                                          }
                                          return Text(
                                            text,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  icon: Builder(
                                    builder: (context) {
                                      final coordinates = creationMap['coordinates'] as Coordinates?;
                                      if (coordinates != null) {
                                        return const Icon(Icons.location_on);
                                      }
                                      return const Icon(Icons.location_off);
                                    },
                                  ),
                                  onPressed: () async {
                                    LatLng initCoords = const LatLng(12.130717, -86.253267);
                                    if (creationMap['coordinates'] != null) {
                                      final coords = creationMap['coordinates'] as Coordinates;
                                      initCoords = LatLng(coords.latitude, coords.longitude);
                                    }

                                    final result = await showMapBottomModal(
                                      context,
                                      title: "Coordenadas",
                                      initialCenter: initCoords,
                                      markers: [
                                        if (creationMap['coordinates'] != null) ...[
                                          MarkerData(
                                            title: currenBranch?.name ?? "Sin Nombre",
                                            coordinates: creationMap['coordinates'] as Coordinates,
                                          ),
                                        ],
                                      ],
                                    );
                                    if (result != null) {
                                      setState(() {
                                        creationMap['coordinates'] = result;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            TitleTextField(
                              title: "Correo Electronico",
                              initialValue: currenBranch?.email,
                              textInputAction: TextInputAction.next,

                              textCapitalization: TextCapitalization.sentences,
                              validator: (value) {
                                if (value == null) return null;
                                creationMap['email'] = value.trim();
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TitleTextField(
                              title: "Descripción de Rama/Sucursal",
                              initialValue: currenBranch?.description,
                              textInputAction: TextInputAction.next,

                              textCapitalization: TextCapitalization.sentences,
                              validator: (value) {
                                if (value == null) return null;
                                creationMap['description'] = value.trim();
                                return null;
                              },
                            ),

                            const SizedBox(height: 12),

                            if (widget.canChangeCommerce) ...[
                              const SizedBox(height: 12),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _isCommerce,
                                title: const Text(
                                  "Sucursal Comercial",
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                                subtitle: const Text(
                                  "Determina si esta sucursal opera como punto de venta / comercio",
                                ),
                                secondary: Icon(
                                  _isCommerce ? Icons.storefront : Icons.warehouse_outlined,
                                  color: _isCommerce ? Theme.of(context).primaryColor : Colors.grey,
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    _isCommerce = value;
                                    creationMap['isCommerce'] = value;
                                  });
                                },
                              ),
                            ],

                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          bottomNavigationBar: BottomAppBar(
            child: SizedBox(
              height: 50,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      OutlinedButton(
                        child: const Text("Cancelar"),
                        onPressed: () => context.pop(),
                      ),

                      PrimaryMenuButton(
                        label: const Text("Guardar"),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;

                          if (widget.branch == null) {
                            final res = await DialogManager.slideToConfirmActionDialog(
                              context,
                              "Deseas Crear la Rama/Sucursal?",
                            );

                            if (!res) return;

                            if (!context.mounted) return;

                            final createBranch = CreateBranch.fromJson(creationMap);
                            context.read<WriteBranchCubit>().createNewBranch(createBranch, _imageFile);
                            return;
                          }

                          final updateBranch = UpdateBranch.fromJson(creationMap);

                          context.read<WriteBranchCubit>().updateBranch(
                            widget.branch!.id,
                            updateBranch,
                            _imageFile,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
