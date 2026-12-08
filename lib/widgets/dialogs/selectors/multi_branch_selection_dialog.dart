import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/design_system/app_theme_tokens.dart';
import 'package:kardex_business/kardex_business.dart';

/// Abre el selector múltiple de sucursales para filtros y reportes.
///
/// Devuelve la lista de [BranchInDb] seleccionadas al confirmar, o `null` si se
/// cancela el diálogo. Una lista vacía representa "todas las sucursales".
Future<List<BranchInDb>?> showMultiBranchFilterDialog(
  BuildContext context, {
  required List<BranchInDb> initialSelection,
  bool onlyCommerce = true,
  String title = 'Seleccionar sucursales',
  String subtitle = 'Elige una o más sucursales para consultar',
}) {
  return showDialog<List<BranchInDb>>(
    context: context,
    builder: (context) => MultiBranchFilterDialog(
      initialSelection: initialSelection,
      onlyCommerce: onlyCommerce,
      title: title,
      subtitle: subtitle,
    ),
  );
}

class MultiBranchFilterDialog extends StatefulWidget {
  const MultiBranchFilterDialog({
    super.key,
    required this.initialSelection,
    this.onlyCommerce = true,
    this.title = 'Seleccionar sucursales',
    this.subtitle = 'Elige una o más sucursales para consultar',
  });

  final List<BranchInDb> initialSelection;
  final bool onlyCommerce;
  final String title;
  final String subtitle;

  @override
  State<MultiBranchFilterDialog> createState() =>
      _MultiBranchFilterDialogState();
}

class _MultiBranchFilterDialogState
    extends State<MultiBranchFilterDialog> {
  late final Set<String> _selectedIds;
  String _searchQuery = '';
  bool _loading = true;
  String? _error;
  List<BranchInDb> _branches = const [];

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.initialSelection.map((b) => b.id).toSet();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = context.read<BranchesRepository>();
      final raw = repo.branches.isNotEmpty
          ? repo.branches
          : await repo.getAllBranches();
      final filtered = raw.where((b) {
        if (widget.onlyCommerce && !b.isCommerce) return false;
        return true;
      }).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _branches = filtered;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<BranchInDb> get _visibleBranches {
    if (_searchQuery.isEmpty) return _branches;
    return _branches.where((branch) {
      final name = branch.name.toLowerCase();
      final address = branch.address.toLowerCase();
      return name.contains(_searchQuery) || address.contains(_searchQuery);
    }).toList();
  }

  void _toggleBranch(String branchId, bool? selected) {
    setState(() {
      if (selected == true) {
        _selectedIds.add(branchId);
      } else {
        _selectedIds.remove(branchId);
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selectedIds
        ..clear()
        ..addAll(_branches.map((b) => b.id));
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
    });
  }

  void _confirm() {
    final selected = _branches
        .where((branch) => _selectedIds.contains(branch.id))
        .toList();
    Navigator.pop(context, selected);
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final dialogWidth =
        screenSize.width < 600 ? screenSize.width * 0.9 : 520.0;
    final dialogHeight =
        screenSize.height < 700 ? screenSize.height * 0.75 : 520.0;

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
              color: AppThemeTokens.indigo.withValues(alpha: 0.12),
              borderRadius: AppThemeTokens.borderRadiusMd,
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AppThemeTokens.indigo,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                Text(
                  widget.subtitle,
                  style: const TextStyle(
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
            TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Buscar sucursal por nombre o dirección',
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
            if (!_loading && _error == null && _branches.isNotEmpty) ...[
              _BranchSelectionActions(
                onSelectAll: _selectAll,
                onClear: _clearSelection,
                selectedCount: _selectedIds.length,
              ),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _loading ? null : _confirm,
          child: Text(
            _selectedIds.isEmpty
                ? 'Todas (${_branches.length})'
                : 'Aplicar (${_selectedIds.length})',
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No se pudieron cargar las sucursales: $_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppThemeTokens.danger),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loadBranches,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final visible = _visibleBranches;
    if (visible.isEmpty) {
      return const Center(
        child: Text(
          'No se encontraron sucursales',
          style: TextStyle(color: AppThemeTokens.neutral),
        ),
      );
    }

    return ListView.separated(
      itemCount: visible.length,
      separatorBuilder: (context, index) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final branch = visible[index];
        final isSelected = _selectedIds.contains(branch.id);
        final typeLabel = branch.isCommerce ? 'Comercio' : 'Almacén';
        final subtitleText = branch.address.trim().isEmpty
            ? typeLabel
            : '$typeLabel · ${branch.address.trim()}';

        return Material(
          color: isSelected
              ? AppThemeTokens.indigo.withValues(alpha: 0.06)
              : Colors.transparent,
          borderRadius: AppThemeTokens.borderRadiusMd,
          child: CheckboxListTile(
            value: isSelected,
            onChanged: (value) => _toggleBranch(branch.id, value),
            shape: RoundedRectangleBorder(
              borderRadius: AppThemeTokens.borderRadiusMd,
            ),
            controlAffinity: ListTileControlAffinity.leading,
            secondary: CircleAvatar(
              radius: 18,
              backgroundColor: branch.isCommerce
                  ? AppThemeTokens.indigo.withValues(alpha: 0.12)
                  : Colors.blueGrey.withValues(alpha: 0.12),
              child: Icon(
                branch.isCommerce
                    ? Icons.storefront_rounded
                    : Icons.warehouse_rounded,
                size: 18,
                color: branch.isCommerce
                    ? AppThemeTokens.indigo
                    : Colors.blueGrey,
              ),
            ),
            title: Text(
              branch.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              subtitleText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }
}

class _BranchSelectionActions extends StatelessWidget {
  const _BranchSelectionActions({
    required this.onSelectAll,
    required this.onClear,
    required this.selectedCount,
  });

  final VoidCallback onSelectAll;
  final VoidCallback onClear;
  final int selectedCount;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton.icon(
              onPressed: onSelectAll,
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Seleccionar todas'),
            ),
            TextButton(
              onPressed: selectedCount > 0 ? onClear : null,
              child: const Text('Limpiar'),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppThemeTokens.indigo.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            selectedCount == 0
                ? 'Todas'
                : '$selectedCount seleccionadas',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppThemeTokens.indigo,
            ),
          ),
        ),
      ],
    );
  }
}
