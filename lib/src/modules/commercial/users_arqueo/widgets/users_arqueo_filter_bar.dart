import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/config/get_it_config.dart';
import 'package:kardex_app_front/cubits/auth/auth_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/cubit/read_users_arqueo_cubit.dart';
import 'package:kardex_app_front/src/modules/commercial/users_arqueo/dialogs/multi_user_selection_dialog.dart';
import 'package:kardex_app_front/src/tools/role_tools.dart';
import 'package:kardex_app_front/widgets/buttons/primary_menu_button.dart';
import 'package:kardex_app_front/widgets/buttons/secondary_menu_button.dart';
import 'package:kardex_app_front/widgets/date_picker_listile.dart';

class UsersArqueoFilterBar extends StatelessWidget {
  const UsersArqueoFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ReadUsersArqueoCubit>();
    final selectedCount = cubit.selectedUsers.length;
    final isBusy = cubit.isBusy || cubit.state is ReadUsersArqueoLoading;

    return Card(
      key: ValueKey(cubit.state),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: DatePickerListTile(
                key: ValueKey('users_arqueo_date_${cubit.date.hashCode}'),
                defaultDate: cubit.date,
                title: 'Fecha del arqueo',
                isActive: !isBusy,
                onSelected: cubit.setDate,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 280,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        alignment: Alignment.centerLeft,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: Icon(
                        Icons.groups_2_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      label: Row(
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Expanded(
                            child: Text(
                              selectedCount == 0
                                  ? 'Usuarios'
                                  : 'Usuarios ($selectedCount)',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_drop_down,
                            size: 20,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                      onPressed: isBusy
                          ? null
                          : () => _openUserSelection(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PrimaryMenuButton(
                    onPressed: isBusy
                        ? null
                        : () {
                            final branchId =
                                getIt<AuthCubit>().currentBranchId;
                            cubit.loadReports(branchId);
                          },
                    label: const Text('Filtrar'),
                    icon: const Icon(Icons.filter_alt_rounded),
                  ),
                  SecondaryMenuButton(
                    onPressed: isBusy ? null : cubit.clearFilters,
                    icon: const Icon(Icons.clear),
                    label: const Text('Limpiar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUserSelection(BuildContext context) async {
    final cubit = context.read<ReadUsersArqueoCubit>();
    final branchId = getIt<AuthCubit>().currentBranchId;
    final (isSeller, sellerUser) = RoleTools.isSeller();

    final selection = await showMultiUserSelectionDialog(
      context,
      initialSelection: cubit.selectedUsers,
      branchId: branchId,
      lockedUser: isSeller ? sellerUser : null,
    );

    if (selection == null) return;
    await cubit.setUsers(selection);
  }
}
