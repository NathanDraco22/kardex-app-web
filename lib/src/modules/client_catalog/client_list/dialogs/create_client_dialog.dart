import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/client_catalog/client_list/cubit/client_write_cubit.dart';
import 'package:kardex_app_front/src/modules/client_catalog/client_list/widgets/client_price_level_dropdown.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:latlong2/latlong.dart';

Future<ClientInDb?> showCreateClientDialog(BuildContext context, {ClientInDb? client}) async {
  final writeCubit = context.read<WriteClientCubit>();

  final res = await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) {
        return BlocProvider.value(
          value: writeCubit,
          child: WriteClientDialog(
            client: client,
          ),
        );
      },
    ),
  );

  return res;
}

class WriteClientDialog extends StatefulWidget {
  const WriteClientDialog({
    super.key,
    this.client,
  });

  final ClientInDb? client;

  @override
  State<WriteClientDialog> createState() => _WriteClientDialogState();
}

class _WriteClientDialogState extends State<WriteClientDialog> {
  final formKey = GlobalKey<FormState>();
  final creationMap = {};
  late final TextEditingController _groupController;

  bool isActive = true;
  bool isCreditActive = true;
  int creditLimit = 0;
  bool usePreferredPrice = false;
  int defaultPriceLevel = 1;
  String? _selectedGroupName;
  Map<String, dynamic> _fiscalProps = const {};

  bool get _useClientPreferredPrices {
    if (!getIt.isRegistered<AppSettingsCubit>()) return false;
    return getIt<AppSettingsCubit>().policy.useClientPreferredPrices;
  }

  bool get _isHondurasSarEnabled {
    if (!getIt.isRegistered<AppSettingsCubit>()) return false;
    final fiscalPolicy = getIt<AppSettingsCubit>().policy.fiscalPolicy;
    return fiscalPolicy.isFiscalEnabled &&
        fiscalPolicy.regime == FiscalRegime.hondurasSar;
  }

  @override
  void initState() {
    final currentGroup = widget.client?.group.trim();
    _selectedGroupName = (currentGroup == null || currentGroup.isEmpty) ? null : currentGroup;
    _groupController = TextEditingController(text: _selectedGroupName ?? '');

    if (widget.client != null) {
      creationMap['coordinates'] = widget.client!.coordinates;
      creationMap['personalReferences'] = List<PersonalReference>.from(widget.client!.personalReferences);
      creditLimit = widget.client!.creditLimit;
      final selection = ClientPricePreferencePolicy.normalize(
        usePreferredPrice: widget.client!.usePreferredPrice,
        defaultPriceLevel: widget.client!.defaultPriceLevel,
      );
      usePreferredPrice = selection.usePreferredPrice;
      defaultPriceLevel = selection.defaultPriceLevel;
      _fiscalProps = Map<String, dynamic>.from(widget.client!.fiscalProps);
    } else {
      creationMap['personalReferences'] = <PersonalReference>[];
      usePreferredPrice = false;
      defaultPriceLevel = 1;
    }
    super.initState();
  }

  void _onPriceLevelChanged({
    required bool usePreferredPrice,
    required int defaultPriceLevel,
  }) {
    setState(() {
      this.usePreferredPrice = usePreferredPrice;
      this.defaultPriceLevel = defaultPriceLevel;
      creationMap['usePreferredPrice'] = usePreferredPrice;
      creationMap['defaultPriceLevel'] = defaultPriceLevel;
    });
  }

  @override
  void dispose() {
    _groupController.dispose();
    super.dispose();
  }

  Future<void> _openGroupSelector() async {
    final result = await showClientGroupSelectionDialog(
      context,
      selectedGroupName: _selectedGroupName,
    );
    if (!mounted || result == null) return;

    setState(() {
      _selectedGroupName = result.group?.name;
      _groupController.text = result.group?.name ?? '';
      creationMap['group'] = result.group?.name ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final writeCubit = context.read<WriteClientCubit>();

    final wordPrefix = widget.client == null ? "Agregar" : "Actualizar";

    if (widget.client != null) {
      isActive = widget.client!.isActive;
      isCreditActive = widget.client!.isCreditActive;
    }

    creationMap['isActive'] = isActive;
    creationMap['isCreditActive'] = isCreditActive;
    creationMap['creditLimit'] = creditLimit;
    creationMap['usePreferredPrice'] = usePreferredPrice;
    creationMap['defaultPriceLevel'] = defaultPriceLevel;

    final currentClient = widget.client;

    return BlocListener<WriteClientCubit, WriteClientState>(
      listener: (context, state) async {
        if (state is WriteClientInProgress) {
          LoadingDialogManager.showLoadingDialog(context);
        }
        if (state is WriteClientSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          context.pop(state.client);
        }

        if (state is DeleteClientSuccess) {
          LoadingDialogManager.closeLoadingDialog(context);
          await DialogManager.showInfoDialog(
            context,
            "Se ha borrado el cliente ${state.client.name}",
          );
          if (!context.mounted) return;
          context.pop(state.client);
        }
        if (state is WriteClientError) {
          LoadingDialogManager.closeLoadingDialog(context);
          DialogManager.showErrorDialog(context, state.error);
        }
      },
      child: Form(
        key: formKey,
        child: Scaffold(
          appBar: AppBar(
            title: Text("$wordPrefix Cliente"),
          ),
          bottomNavigationBar: BottomAppBar(
            child: SizedBox(
              height: 60,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      OutlinedButton(
                        onPressed: () {
                          context.pop();
                        },
                        child: const Text("Cancelar"),
                      ),
                      PrimaryMenuButton(
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;

                          if (_isHondurasSarEnabled &&
                              (_fiscalProps.isNotEmpty ||
                                  (widget.client?.fiscalProps.isNotEmpty ?? false))) {
                            creationMap['fiscalProps'] = _fiscalProps;
                          }

                          if (widget.client == null) {
                            final createClient = CreateClient.fromJson(creationMap);
                            writeCubit.createNewClient(createClient);
                          } else {
                            final updateClient = UpdateClient.fromJson(creationMap);
                            writeCubit.updateClient(widget.client!.id, updateClient);
                          }
                        },
                        label: Text("$wordPrefix Cliente"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: Center(
            child: Card(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(16),
                  children: [
                    TitleTextField(
                      key: const ValueKey("name_field"),
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      title: "Nombre Completo*",
                      onEditingComplete: () => FocusScope.of(context).nextFocus(),
                      initialValue: widget.client?.name,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "El campo es requerido";
                        }
                        creationMap["name"] = value.trim();
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Flexible(
                          child: TitleTextField(
                            key: const ValueKey("cardId_field"),
                            initialValue: widget.client?.cardId,
                            title: "Cedula",
                            onEditingComplete: () => FocusScope.of(context).nextFocus(),
                            validator: (value) {
                              if (value == null) {
                                return null;
                              }
                              creationMap["cardId"] = value.trim();
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: TitleTextField(
                            key: const ValueKey("phone_field"),
                            initialValue: widget.client?.phone,
                            title: "Telefono",
                            onEditingComplete: () => FocusScope.of(context).nextFocus(),
                            validator: (value) {
                              creationMap["phone"] = value?.trim();
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    TitleTextField(
                      key: const ValueKey("location_field"),
                      title: "Ubicacion (Ciudad)*",
                      textInputAction: TextInputAction.next,
                      initialValue: widget.client?.location,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "El campo es requerido";
                        }

                        creationMap["location"] = value.trim();
                        return null;
                      },
                    ),

                    const SizedBox(height: 12),

                    TitleTextField(
                      key: const ValueKey("address_field"),
                      title: "Direccion",
                      textInputAction: TextInputAction.next,
                      initialValue: widget.client?.address,
                      validator: (value) {
                        creationMap["address"] = value?.trim();
                        return null;
                      },
                    ),

                    const SizedBox(height: 12),

                    TitleTextField(
                      key: const ValueKey("email_field"),
                      title: "Correo Electronico (Email)",
                      textInputAction: TextInputAction.next,
                      initialValue: widget.client?.email,
                      validator: (value) {
                        creationMap["email"] = value?.trim();
                        return null;
                      },
                    ),

                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TitleTextField(
                            title: "Grupo de Clientes",
                            controller: _groupController,
                            readOnly: true,
                            onTap: _openGroupSelector,
                            decoration: const InputDecoration(
                              hintText: "Sin grupo",
                              suffixIcon: Icon(Icons.arrow_drop_down),
                            ),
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
                                    title: widget.client?.name ?? "Sin Nombre",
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

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Builder(
                          builder: (context) {
                            final refs = creationMap['personalReferences'] as List<PersonalReference>? ?? [];
                            return OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Theme.of(context).colorScheme.primary,
                              ),
                              onPressed: () async {
                                final updatedRefs = await showClientPersonalReferenceEditor(
                                  context,
                                  refs,
                                );

                                if (updatedRefs != null) {
                                  setState(() {
                                    creationMap['personalReferences'] = updatedRefs;
                                  });
                                }
                              },
                              icon: const Icon(Icons.group),
                              label: Text("Referencias Personales (${refs.length})"),
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    StatefulBuilder(
                      builder: (context, setState) {
                        return SwitchListTile(
                          focusNode: FocusNode(skipTraversal: true),
                          tileColor: Colors.grey.shade100,
                          value: isActive,
                          onChanged: (value) {
                            isActive = value;
                            creationMap["isActive"] = value;
                            setState(() {});
                          },
                          title: const Text("Activo"),
                        );
                      },
                    ),

                    StatefulBuilder(
                      builder: (context, setState) {
                        return SwitchListTile(
                          focusNode: FocusNode(skipTraversal: true),
                          tileColor: Colors.grey.shade100,
                          value: isCreditActive,
                          onChanged: (value) {
                            isCreditActive = value;
                            creationMap["isCreditActive"] = value;
                            setState(() {});
                          },
                          title: const Text("Credito Activo"),
                        );
                      },
                    ),

                    const SizedBox(height: 12),
                    TitleTextField(
                      key: const ValueKey("creditLimit_field"),
                      title: "Limite de Credito",
                      initialValue: NumberFormatter.convertFromCentsToUnitsCurrency(creditLimit),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onEditingComplete: () => FocusScope.of(context).nextFocus(),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          creditLimit = 0;
                        } else {
                          final parsed = double.tryParse(value.replaceAll(',', ''));
                          if (parsed != null) {
                            creditLimit = (parsed * 100).toInt();
                          }
                        }
                        creationMap["creditLimit"] = creditLimit;
                        return null;
                      },
                    ),

                    if (_useClientPreferredPrices) ...[
                      const SizedBox(height: 12),
                      ClientPriceLevelDropdown(
                        usePreferredPrice: usePreferredPrice,
                        defaultPriceLevel: defaultPriceLevel,
                        onChanged: _onPriceLevelChanged,
                      ),
                    ],

                    if (_isHondurasSarEnabled) ...[
                      const SizedBox(height: 12),
                      HondurasSarClientFiscalSection(
                        initialFiscalProps: widget.client?.fiscalProps,
                        initialCardId: widget.client?.cardId,
                        onChanged: (props) {
                          _fiscalProps = props;
                        },
                      ),
                    ],

                    if (currentClient != null) ...[
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          SecondaryMenuButton(
                            foregroundColor: Colors.red,
                            borderColor: Colors.red.shade200,
                            onPressed: () async {
                              final res = await DialogManager.slideToConfirmDeleteActionDialog(
                                context,
                                "Deseas eliminar el cliente ${currentClient.name}?",
                              );
                              if (!res) return;
                              writeCubit.deleteClient(currentClient.id);
                            },
                            label: const Text("Eliminar Cliente"),
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
