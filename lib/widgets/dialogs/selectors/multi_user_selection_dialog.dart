import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/src/cubits/read_active_users/read_active_users_cubit.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';

/// Abre el selector múltiple de usuarios activos de la sucursal.
///
/// Cuando [lockedUser] viene informado (por ejemplo, para vendedores) el
/// diálogo muestra únicamente ese usuario y no permite quitar la selección.
Future<List<UserInDb>?> showMultiUserSelectionDialog(
  BuildContext context, {
  required List<UserInDb> initialSelection,
  UserInDb? lockedUser,
  UserInDb? currentUser,
}) {
  return showDialog<List<UserInDb>>(
    context: context,
    builder: (context) => MultiUserSelectionDialog(
      initialSelection: initialSelection,
      lockedUser: lockedUser,
      currentUser: currentUser,
    ),
  );
}

class MultiUserSelectionDialog extends StatelessWidget {
  const MultiUserSelectionDialog({
    super.key,
    required this.initialSelection,
    this.lockedUser,
    this.currentUser,
  });

  final List<UserInDb> initialSelection;
  final UserInDb? lockedUser;
  final UserInDb? currentUser;

  @override
  Widget build(BuildContext context) {
    final usersRepository = context.read<UsersRepository>();

    return BlocProvider(
      create: (context) => ReadActiveUsersCubit(
        usersRepository: usersRepository,
      )..loadActiveUsers(),
      child: _MultiUserSelectionContent(
        initialSelection: initialSelection,
        lockedUser: lockedUser,
        currentUser: currentUser,
      ),
    );
  }
}

class _MultiUserSelectionContent extends StatefulWidget {
  const _MultiUserSelectionContent({
    required this.initialSelection,
    this.lockedUser,
    this.currentUser,
  });

  final List<UserInDb> initialSelection;
  final UserInDb? lockedUser;
  final UserInDb? currentUser;

  @override
  State<_MultiUserSelectionContent> createState() => _MultiUserSelectionContentState();
}

class _MultiUserSelectionContentState extends State<_MultiUserSelectionContent> {
  late final Set<String> _selectedIds;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.initialSelection.map((user) => user.id).toSet();
    final lockedUser = widget.lockedUser;
    if (lockedUser != null) {
      _selectedIds
        ..clear()
        ..add(lockedUser.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final dialogWidth = screenSize.width < 600 ? screenSize.width * 0.9 : 520.0;
    final dialogHeight = screenSize.height < 700 ? screenSize.height * 0.75 : 560.0;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: AppThemeTokens.borderRadiusXl,
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 12, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppThemeTokens.info.withValues(alpha: 0.12),
              borderRadius: AppThemeTokens.borderRadiusMd,
            ),
            child: const Icon(
              Icons.groups_2_outlined,
              color: AppThemeTokens.info,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Seleccionar usuarios',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                ),
                Text(
                  'Arqueo de efectivo por usuario',
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 12,
                    color: AppThemeTokens.neutral,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      content: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.lockedUser == null) ...[
              TextField(
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.trim().toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre o rol',
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  filled: true,
                  fillColor: AppThemeTokens.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: AppThemeTokens.borderRadiusMd,
                    borderSide: const BorderSide(
                      color: AppThemeTokens.borderLight,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppThemeTokens.borderRadiusMd,
                    borderSide: const BorderSide(
                      color: AppThemeTokens.borderLight,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              BlocBuilder<ReadActiveUsersCubit, ReadActiveUsersState>(
                builder: (context, state) {
                  if (state is! ReadActiveUsersSuccess) {
                    return const SizedBox.shrink();
                  }
                  return _SelectionActions(
                    onSelectAll: () => _selectAll(_availableUsers(state.users)),
                    onClear: _clearSelection,
                    selectedCount: _selectedIds.length,
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: BlocBuilder<ReadActiveUsersCubit, ReadActiveUsersState>(
                builder: (context, state) {
                  if (state is ReadActiveUsersLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state is ReadActiveUsersError) {
                    return Center(
                      child: Text(
                        'No se pudieron cargar los usuarios: ${state.message}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppThemeTokens.danger),
                      ),
                    );
                  }

                  if (state is ReadActiveUsersSuccess) {
                    final users = _visibleUsers(_availableUsers(state.users));
                    if (users.isEmpty) {
                      return const Center(
                        child: Text(
                          'No se encontraron usuarios',
                          style: TextStyle(color: AppThemeTokens.neutral),
                        ),
                      );
                    }

                    return ListView.separated(
                      itemCount: users.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final locked = widget.lockedUser != null;
                        final isSelected = locked || _selectedIds.contains(user.id);

                        return Material(
                          color: isSelected ? AppThemeTokens.info.withValues(alpha: 0.06) : Colors.transparent,
                          borderRadius: AppThemeTokens.borderRadiusMd,
                          child: CheckboxListTile(
                            value: isSelected,
                            onChanged: locked ? null : (value) => _toggleUser(user.id, value),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppThemeTokens.borderRadiusMd,
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                            secondary: _UserAvatar(user: user),
                            title: Text(
                              user.username,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(_roleLabel(user)),
                          ),
                        );
                      },
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _apply,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text('Aplicar (${_selectedIds.length})'),
        ),
      ],
    );
  }

  /// Usuarios seleccionables: selección inicial, activos de la sucursal y el
  /// usuario autenticado. El usuario actual se muestra primero y se conserva
  /// aunque no esté asociado a la sucursal (por ejemplo, un Admin).
  List<UserInDb> _availableUsers(List<UserInDb> activeUsers) {
    final byId = <String, UserInDb>{};
    for (final user in widget.initialSelection) {
      byId[user.id] = user;
    }
    for (final user in activeUsers) {
      byId[user.id] = user;
    }

    final currentUser = widget.currentUser;
    if (currentUser != null) {
      byId.putIfAbsent(currentUser.id, () => currentUser);
    }

    final users = byId.values.toList();
    if (currentUser != null) {
      final currentIndex = users.indexWhere((user) => user.id == currentUser.id);
      if (currentIndex > 0) {
        final user = users.removeAt(currentIndex);
        users.insert(0, user);
      }
    }

    return users;
  }

  List<UserInDb> _visibleUsers(List<UserInDb> users) {
    final lockedUser = widget.lockedUser;
    if (lockedUser != null) {
      return [lockedUser];
    }

    if (_searchQuery.isEmpty) return users;

    return users.where((user) {
      return user.username.toLowerCase().contains(_searchQuery) ||
          _roleLabel(user).toLowerCase().contains(_searchQuery);
    }).toList();
  }

  void _toggleUser(String userId, bool? value) {
    setState(() {
      if (value == true) {
        _selectedIds.add(userId);
      } else {
        _selectedIds.remove(userId);
      }
    });
  }

  void _selectAll(List<UserInDb> users) {
    setState(() {
      _selectedIds.addAll(_visibleUsers(users).map((user) => user.id));
    });
  }

  void _clearSelection() {
    setState(_selectedIds.clear);
  }

  void _apply() {
    final lockedUser = widget.lockedUser;
    if (lockedUser != null) {
      Navigator.pop(context, <UserInDb>[lockedUser]);
      return;
    }

    final state = context.read<ReadActiveUsersCubit>().state;
    if (state is! ReadActiveUsersSuccess) {
      Navigator.pop(context, <UserInDb>[]);
      return;
    }

    final selectedUsers = _availableUsers(
      state.users,
    ).where((user) => _selectedIds.contains(user.id)).toList();

    Navigator.pop(context, selectedUsers);
  }

  String _roleLabel(UserInDb user) {
    if (user is UserInDbWithRole) {
      return user.userRole.name;
    }
    return user.role;
  }
}

class _SelectionActions extends StatelessWidget {
  const _SelectionActions({
    required this.onSelectAll,
    required this.onClear,
    required this.selectedCount,
  });

  final VoidCallback onSelectAll;
  final VoidCallback onClear;
  final int selectedCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            '$selectedCount seleccionados',
            style: const TextStyle(
              color: AppThemeTokens.neutral,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        TextButton(
          onPressed: onSelectAll,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Seleccionar todos'),
        ),
        TextButton(
          onPressed: selectedCount == 0 ? null : onClear,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Limpiar'),
        ),
      ],
    );
  }
}

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.user});

  final UserInDb user;

  @override
  Widget build(BuildContext context) {
    final name = user.username.trim();
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

    return CircleAvatar(
      radius: 18,
      backgroundColor: AppThemeTokens.info.withValues(alpha: 0.14),
      child: Text(
        initial,
        style: const TextStyle(
          color: AppThemeTokens.info,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
