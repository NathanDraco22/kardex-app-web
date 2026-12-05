import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_app_front/widgets/super_widgets/search_debounce.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:material_ui/material_ui.dart';

class UnitSelection {
  const UnitSelection(this.unit);

  final UnitInDb unit;
}

Future<UnitSelection?> showUnitSelectionDialog(
  BuildContext context, {
  String? selectedUnitName,
}) async {
  return await showDialog<UnitSelection?>(
    context: context,
    builder: (context) => UnitSelectionDialog(
      selectedUnitName: selectedUnitName,
    ),
  );
}

class UnitSelectionDialog extends StatefulWidget {
  const UnitSelectionDialog({
    super.key,
    this.selectedUnitName,
  });

  final String? selectedUnitName;

  @override
  State<UnitSelectionDialog> createState() => _UnitSelectionDialogState();
}

class _UnitSelectionDialogState extends State<UnitSelectionDialog> {
  String _searchQuery = '';
  List<UnitInDb> _units = const [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final repo = context.read<UnitsRepository>();
    if (repo.units.isNotEmpty) {
      _units = List<UnitInDb>.of(repo.units);
    } else {
      _loadUnits();
    }
  }

  Future<void> _loadUnits() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final units = await context.read<UnitsRepository>().getAllUnits();
      if (!mounted) return;
      setState(() {
        _units = List<UnitInDb>.of(units);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  void _onSearch(String value) {
    setState(() {
      _searchQuery = value.trim().toLowerCase();
    });
  }

  List<UnitInDb> _filterUnits(List<UnitInDb> units) {
    if (_searchQuery.isEmpty) return units;

    return units.where((unit) {
      return unit.name.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final dialogHeight = (MediaQuery.sizeOf(context).height * 0.68).clamp(320.0, 620.0).toDouble();
    final selectedUnitName = widget.selectedUnitName?.trim();

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(child: Text("Buscar Unidad de Medida")),
          IconButton(
            tooltip: "Cerrar",
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      content: SizedBox(
        width: 540,
        height: dialogHeight,
        child: Column(
          children: [
            SearchFieldDebounced(
              autoFocus: true,
              hintText: "Nombre",
              duration: const Duration(milliseconds: 250),
              onSearch: _onSearch,
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _buildBody(selectedUnitName),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(String? selectedUnitName) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Error: $_errorMessage",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadUnits,
                icon: const Icon(Icons.refresh),
                label: const Text("Reintentar"),
              ),
            ],
          ),
        ),
      );
    }

    if (_units.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            "Aún no hay unidades de medida registradas.",
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final filteredUnits = _filterUnits(_units);
    if (filteredUnits.isEmpty) {
      return const Center(child: Text("No se encontraron unidades"));
    }

    return ListView.separated(
      itemCount: filteredUnits.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final unit = filteredUnits[index];
        final isSelected =
            selectedUnitName != null &&
            selectedUnitName.isNotEmpty &&
            unit.name.trim() == selectedUnitName;

        return _UnitResultTile(
          unit: unit,
          isSelected: isSelected,
          onTap: () => Navigator.pop(context, UnitSelection(unit)),
        );
      },
    );
  }
}

class _UnitResultTile extends StatelessWidget {
  const _UnitResultTile({
    required this.unit,
    required this.isSelected,
    required this.onTap,
  });

  final UnitInDb unit;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = unit.name.trim();
    final initial = name.isEmpty ? null : name.substring(0, 1).toUpperCase();

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        child: initial == null ? const Icon(Icons.straighten_outlined) : Text(initial),
      ),
      title: Text(
        name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: isSelected
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : null,
    );
  }
}
