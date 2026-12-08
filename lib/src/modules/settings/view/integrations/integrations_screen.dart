import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kardex_business/kardex_business.dart';
import 'package:kardex_app_front/src/tools/tools.dart';
import 'package:kardex_app_front/src/modules/settings/view/integrations/cubit/read_integrations_cubit.dart';
import 'package:kardex_app_front/src/modules/settings/view/integrations/cubit/write_integration_cubit.dart';
import 'package:kardex_app_front/src/modules/settings/view/integrations/dialog/edit_integration_dialog.dart';
import 'package:kardex_app_front/src/modules/settings/view/integrations/widgets/integration_card.dart';
import 'package:kardex_app_front/src/tools/loading_dialog.dart';

class IntegrationsScreen extends StatelessWidget {
  const IntegrationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final integrationsRepo = context.read<IntegrationsRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => ReadIntegrationsCubit(integrationsRepo)..loadAllIntegrations(),
        ),
        BlocProvider(
          create: (context) => WriteIntegrationCubit(integrationsRepo),
        ),
      ],
      child: const _Scaffold(),
    );
  }
}

class _Scaffold extends StatelessWidget {
  const _Scaffold();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Integraciones"),
      ),
      body: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  /// Enmascara el token mostrando solo los últimos 4 caracteres.
  String _maskToken(String token) {
    if (token.isEmpty) return "";
    if (token.length <= 4) return "••••••";
    return "•••••• ${token.substring(token.length - 4)}";
  }

  /// Enmascara un webhook de Discord sin exponer su token.
  String _maskWebhook(String webhookUrl) {
    final trimmed = webhookUrl.trim();
    if (trimmed.isEmpty) return "";

    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        uri.host.isNotEmpty &&
        uri.path.contains("/api/webhooks/")) {
      final segments = uri.pathSegments;
      final token = segments.isEmpty ? "" : segments.last;
      final maskedToken =
          token.length <= 4 ? "••••" : token.substring(token.length - 4);
      return "${uri.scheme}://${uri.host}/api/webhooks/••••/$maskedToken";
    }

    return trimmed.length <= 4
        ? "••••"
        : "••••${trimmed.substring(trimmed.length - 4)}";
  }

  void _showEditDialog(
    BuildContext context,
    IntegrationModel integration,
    IntegrationProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (_) => EditIntegrationDialog(
        integration: integration,
        provider: provider,
        onSave: (update) {
          context.read<WriteIntegrationCubit>().updateIntegration(
            integration.id,
            update,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WriteIntegrationCubit, WriteIntegrationState>(
      listener: (context, state) {
        if (state is WriteIntegrationLoading) {
          LoadingDialogManager.showLoadingDialog(context);
        } else {
          LoadingDialogManager.closeLoadingDialog(context);
        }

        if (state is WriteIntegrationSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
          context.read<ReadIntegrationsCubit>().loadAllIntegrations();
        }
        if (state is WriteIntegrationError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
      },
      child: BlocBuilder<ReadIntegrationsCubit, ReadIntegrationsState>(
        builder: (context, state) {
          if (state is ReadIntegrationsLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is ReadIntegrationsError) {
            return Center(child: Text("Error: ${state.message}"));
          } else if (state is ReadIntegrationsLoaded) {
            final integrations = state.integrations;
            if (integrations.isEmpty) {
              return const Center(child: Text("No hay integraciones disponibles"));
            }

            final integration = integrations.first;
            final telegram = integration.telegram;
            final mattermost = integration.mattermost;
            final discord = integration.discord;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                vertical: 16,
              ),
              child: Column(
                children: [
                  IntegrationCard(
                    title: "Telegram",
                    icon: Icons.send,
                    isActive: telegram.isActive,
                    items: [
                      IntegrationInfoItem(
                        label: "Report ID",
                        value: telegram.reportId,
                        icon: Icons.description,
                      ),
                      IntegrationInfoItem(
                        label: "Adjustment ID",
                        value: telegram.adjustmentId,
                        icon: Icons.tune,
                      ),
                    ],
                    onEdit: () => _showEditDialog(
                      context,
                      integration,
                      IntegrationProvider.telegram,
                    ),
                    onTest: () => context
                        .read<IntegrationsRepository>()
                        .sendTelegramTestNotification(),
                  ),
                  IntegrationCard(
                    title: "Mattermost",
                    icon: Icons.forum,
                    isActive: mattermost.isActive,
                    items: [
                      IntegrationInfoItem(
                        label: "URL",
                        value: mattermost.url,
                        icon: Icons.link,
                      ),
                      IntegrationInfoItem(
                        label: "Token",
                        value: _maskToken(mattermost.botToken),
                        icon: Icons.key,
                      ),
                      IntegrationInfoItem(
                        label: "Report channel ID",
                        value: mattermost.reportId,
                        icon: Icons.description,
                      ),
                      IntegrationInfoItem(
                        label: "Adjustment channel ID",
                        value: mattermost.adjustmentId,
                        icon: Icons.tune,
                      ),
                    ],
                    onEdit: () => _showEditDialog(
                      context,
                      integration,
                      IntegrationProvider.mattermost,
                    ),
                    onTest: () => context
                        .read<IntegrationsRepository>()
                        .sendMattermostTestNotification(),
                  ),
                  IntegrationCard(
                    title: "Discord",
                    icon: Icons.chat_bubble,
                    isActive: discord.isActive,
                    items: [
                      IntegrationInfoItem(
                        label: "Webhook reportes",
                        value: _maskWebhook(discord.reportWebhookUrl),
                        icon: Icons.description,
                      ),
                      IntegrationInfoItem(
                        label: "Webhook ajustes",
                        value: _maskWebhook(discord.adjustmentWebhookUrl),
                        icon: Icons.tune,
                      ),
                    ],
                    onEdit: () => _showEditDialog(
                      context,
                      integration,
                      IntegrationProvider.discord,
                    ),
                    onTest: () => context
                        .read<IntegrationsRepository>()
                        .sendDiscordTestNotification(),
                  ),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
