import 'package:material_ui/material_ui.dart';
import 'package:kardex_business/kardex_business.dart';

/// Proveedores de notificaciones soportados por la pantalla de Integraciones.
enum IntegrationProvider { telegram, mattermost, discord }

class EditIntegrationDialog extends StatefulWidget {
  final IntegrationModel integration;
  final IntegrationProvider provider;
  final Function(UpdateIntegration) onSave;

  const EditIntegrationDialog({
    super.key,
    required this.integration,
    required this.provider,
    required this.onSave,
  });

  @override
  State<EditIntegrationDialog> createState() => _EditIntegrationDialogState();
}

class _EditIntegrationDialogState extends State<EditIntegrationDialog> {
  late TextEditingController _urlController;
  late TextEditingController _botTokenController;
  late TextEditingController _reportIdController;
  late TextEditingController _adjustmentIdController;
  late TextEditingController _reportWebhookController;
  late TextEditingController _adjustmentWebhookController;
  late bool _isActive;

  bool _obscureToken = true;
  String? _urlError;
  String? _botTokenError;
  String? _reportWebhookError;
  String? _adjustmentWebhookError;

  bool get _isMattermost => widget.provider == IntegrationProvider.mattermost;

  bool get _isDiscord => widget.provider == IntegrationProvider.discord;

  String get _title {
    if (_isDiscord) return "Editar Discord";
    if (_isMattermost) return "Editar Mattermost";
    return "Editar Telegram";
  }

  @override
  void initState() {
    super.initState();
    final telegram = widget.integration.telegram;
    final mattermost = widget.integration.mattermost;
    final discord = widget.integration.discord;

    _urlController = TextEditingController(
      text: _isMattermost ? mattermost.url : "",
    );
    _botTokenController = TextEditingController(
      text: _isMattermost ? mattermost.botToken : "",
    );
    _reportIdController = TextEditingController(
      text: _isMattermost ? mattermost.reportId : telegram.reportId,
    );
    _adjustmentIdController = TextEditingController(
      text: _isMattermost ? mattermost.adjustmentId : telegram.adjustmentId,
    );
    _reportWebhookController = TextEditingController(
      text: _isDiscord ? discord.reportWebhookUrl : "",
    );
    _adjustmentWebhookController = TextEditingController(
      text: _isDiscord ? discord.adjustmentWebhookUrl : "",
    );
    _isActive = _isDiscord
        ? discord.isActive
        : (_isMattermost ? mattermost.isActive : telegram.isActive);
  }

  @override
  void dispose() {
    _urlController.dispose();
    _botTokenController.dispose();
    _reportIdController.dispose();
    _adjustmentIdController.dispose();
    _reportWebhookController.dispose();
    _adjustmentWebhookController.dispose();
    super.dispose();
  }

  bool _isValidUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == "http" || uri.scheme == "https") &&
        uri.host.isNotEmpty;
  }

  bool _validateMattermost() {
    String? urlError;
    String? botTokenError;

    if (_isActive) {
      if (_urlController.text.trim().isEmpty) {
        urlError = "La URL del servidor es obligatoria";
      } else if (!_isValidUrl(_urlController.text)) {
        urlError = "La URL debe iniciar con http:// o https://";
      }
      if (_botTokenController.text.trim().isEmpty) {
        botTokenError = "El bot token es obligatorio";
      }
    }

    setState(() {
      _urlError = urlError;
      _botTokenError = botTokenError;
    });

    return urlError == null && botTokenError == null;
  }

  /// Valida un webhook de Discord. Vacío es válido (ese tipo no se envía).
  String? _validateDiscordWebhook(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) {
      return "El webhook no es una URL válida";
    }
    if (uri.scheme != "https") {
      return "El webhook debe iniciar con https://";
    }

    final host = uri.host.toLowerCase();
    final isOfficialHost = host == "discord.com" ||
        host == "discordapp.com" ||
        host.endsWith(".discord.com") ||
        host.endsWith(".discordapp.com");
    if (!isOfficialHost) {
      return "El host debe ser de Discord (discord.com)";
    }
    final webhookPath = RegExp(r'^/api/webhooks/\d+/[A-Za-z0-9_-]+/?$');
    if (!webhookPath.hasMatch(uri.path)) {
      return "El link debe ser /api/webhooks/<id>/<token>";
    }

    return null;
  }

  bool _validateDiscord() {
    final report = _reportWebhookController.text.trim();
    final adjustment = _adjustmentWebhookController.text.trim();

    String? reportError = _validateDiscordWebhook(report);
    String? adjustmentError = _validateDiscordWebhook(adjustment);

    if (_isActive && report.isEmpty && adjustment.isEmpty) {
      const message = "Configura al menos un webhook";
      reportError = message;
      adjustmentError = message;
    }

    setState(() {
      _reportWebhookError = reportError;
      _adjustmentWebhookError = adjustmentError;
    });

    return reportError == null && adjustmentError == null;
  }

  void _clearErrors() {
    _urlError = null;
    _botTokenError = null;
    _reportWebhookError = null;
    _adjustmentWebhookError = null;
  }

  void _onSave() {
    if (_isDiscord) {
      if (!_validateDiscord()) return;

      final updatedDiscord = widget.integration.discord.copyWith(
        isActive: _isActive,
        reportWebhookUrl: _reportWebhookController.text.trim(),
        adjustmentWebhookUrl: _adjustmentWebhookController.text.trim(),
      );

      widget.onSave(UpdateIntegration(discord: updatedDiscord));
    } else if (_isMattermost) {
      if (!_validateMattermost()) return;

      final updatedMattermost = widget.integration.mattermost.copyWith(
        isActive: _isActive,
        url: _urlController.text.trim(),
        botToken: _botTokenController.text.trim(),
        reportId: _reportIdController.text.trim(),
        adjustmentId: _adjustmentIdController.text.trim(),
      );

      widget.onSave(UpdateIntegration(mattermost: updatedMattermost));
    } else {
      final updatedTelegram = widget.integration.telegram.copyWith(
        isActive: _isActive,
        reportId: _reportIdController.text,
        adjustmentId: _adjustmentIdController.text,
      );

      widget.onSave(UpdateIntegration(telegram: updatedTelegram));
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text("Activo"),
              value: _isActive,
              onChanged: (value) {
                setState(() {
                  _isActive = value;
                  _clearErrors();
                });
              },
            ),
            if (_isMattermost) ...[
              TextField(
                enabled: _isActive,
                controller: _urlController,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: "URL del servidor",
                  hintText: "https://mattermost.ejemplo.com",
                  errorText: _urlError,
                ),
                onChanged: (_) {
                  if (_urlError != null) {
                    setState(() {
                      _urlError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: _isActive,
                controller: _botTokenController,
                obscureText: _obscureToken,
                decoration: InputDecoration(
                  labelText: "Bot token",
                  errorText: _botTokenError,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureToken ? Icons.visibility : Icons.visibility_off,
                    ),
                    tooltip: _obscureToken ? "Mostrar token" : "Ocultar token",
                    onPressed: () {
                      setState(() {
                        _obscureToken = !_obscureToken;
                      });
                    },
                  ),
                ),
                onChanged: (_) {
                  if (_botTokenError != null) {
                    setState(() {
                      _botTokenError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
            if (_isDiscord) ...[
              TextField(
                controller: _reportWebhookController,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: "Webhook reportes",
                  hintText: "https://discord.com/api/webhooks/…",
                  errorText: _reportWebhookError,
                ),
                onChanged: (_) {
                  if (_reportWebhookError != null) {
                    setState(() {
                      _reportWebhookError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _adjustmentWebhookController,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: "Webhook ajustes",
                  hintText: "https://discord.com/api/webhooks/…",
                  errorText: _adjustmentWebhookError,
                ),
                onChanged: (_) {
                  if (_adjustmentWebhookError != null) {
                    setState(() {
                      _adjustmentWebhookError = null;
                    });
                  }
                },
              ),
            ] else ...[
              TextField(
                enabled: _isActive,
                controller: _reportIdController,
                decoration: InputDecoration(
                  labelText: _isMattermost ? "Report channel ID" : "Report ID",
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                enabled: _isActive,
                controller: _adjustmentIdController,
                decoration: InputDecoration(
                  labelText: _isMattermost
                      ? "Adjustment channel ID"
                      : "Adjustment ID",
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("Cancelar"),
        ),
        FilledButton(
          onPressed: _onSave,
          child: const Text("Guardar"),
        ),
      ],
    );
  }
}
