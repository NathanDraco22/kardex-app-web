import 'package:material_ui/material_ui.dart';
import 'package:kardex_app_front/widgets/buttons/primary_menu_button.dart';

/// Fila de información de una tarjeta de integración.
class IntegrationInfoItem {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  const IntegrationInfoItem({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });
}

/// Tarjeta reutilizable para un proveedor de notificaciones.
///
/// Muestra el estado activo/inactivo, las filas de información del proveedor,
/// un botón para editar y un botón de prueba cuyo comportamiento se inyecta
/// mediante [onTest].
class IntegrationCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isActive;
  final List<IntegrationInfoItem> items;
  final VoidCallback onEdit;
  final Future<void> Function() onTest;

  const IntegrationCard({
    super.key,
    required this.title,
    required this.icon,
    required this.isActive,
    required this.items,
    required this.onEdit,
    required this.onTest,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: "Editar $title",
                  onPressed: onEdit,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _InfoRow(
              label: "Estado",
              value: isActive ? "Activo" : "Inactivo",
              icon: isActive ? Icons.check_circle : Icons.cancel,
              color: isActive ? Colors.green : Colors.grey,
            ),
            for (final item in items) ...[
              const Divider(),
              _InfoRow(
                label: item.label,
                value: item.value,
                icon: item.icon,
                color: item.color,
              ),
            ],
            const Divider(),
            _IntegrationTestButton(onTest: onTest),
          ],
        ),
      ),
    );
  }
}

class _IntegrationTestButton extends StatefulWidget {
  final Future<void> Function() onTest;

  const _IntegrationTestButton({required this.onTest});

  @override
  State<_IntegrationTestButton> createState() => _IntegrationTestButtonState();
}

class _IntegrationTestButtonState extends State<_IntegrationTestButton> {
  bool _isLoading = false;

  Future<void> _sendTest() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });

    try {
      await widget.onTest();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: PrimaryMenuButton(
        onPressed: _sendTest,
        label: _isLoading
            ? const LinearProgressIndicator()
            : const Text("Enviar Prueba"),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: color ?? Colors.grey[700]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  value.isEmpty ? "No configurado" : value,
                  style: const TextStyle(
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
