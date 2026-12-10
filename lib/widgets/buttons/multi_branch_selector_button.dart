import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/dialogs/selectors/multi_branch_selection_dialog.dart';
import 'package:kardex_business/kardex_business.dart';

/// Botón reutilizable para seleccionar una o varias sucursales mediante
/// [showMultiBranchFilterDialog].
///
/// Una lista vacía en [selectedBranches] representa "Todas las sucursales".
class MultiBranchSelectorButton extends StatelessWidget {
  const MultiBranchSelectorButton({
    super.key,
    required this.selectedBranches,
    required this.onSelectionChanged,
    this.onlyCommerce = true,
    this.enabled = true,
    this.emptyLabel = 'Todas las sucursales',
    this.width,
  });

  final List<BranchInDb> selectedBranches;
  final ValueChanged<List<BranchInDb>> onSelectionChanged;
  final bool onlyCommerce;
  final bool enabled;
  final String emptyLabel;
  final double? width;

  String get _label {
    if (selectedBranches.isEmpty) return emptyLabel;
    if (selectedBranches.length == 1) return selectedBranches.first.name;
    return 'Sucursales (${selectedBranches.length})';
  }

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        alignment: Alignment.centerLeft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      icon: Icon(
        Icons.storefront_rounded,
        color: Theme.of(context).colorScheme.primary,
        size: 20,
      ),
      label: Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          Expanded(
            child: Text(
              _label,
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
      onPressed: enabled ? () => _openDialog(context) : null,
    );

    if (width != null) {
      return SizedBox(width: width, child: button);
    }
    return button;
  }

  Future<void> _openDialog(BuildContext context) async {
    final selection = await showMultiBranchFilterDialog(
      context,
      initialSelection: selectedBranches,
      onlyCommerce: onlyCommerce,
    );
    if (selection == null) return;
    onSelectionChanged(selection);
  }
}
