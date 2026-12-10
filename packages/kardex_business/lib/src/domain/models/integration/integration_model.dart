import 'package:kardex_business/src/domain/models/integration/discord_integration.dart';
import 'package:kardex_business/src/domain/models/integration/mattermost_integration.dart';
import 'package:kardex_business/src/domain/models/integration/telegram_integration.dart';

class IntegrationModel {
  final String id;
  final TelegramIntegration telegram;
  final MattermostIntegration mattermost;
  final DiscordIntegration discord;
  final int createdAt;
  final int? updatedAt;

  IntegrationModel({
    required this.id,
    required this.telegram,
    this.mattermost = const MattermostIntegration(),
    this.discord = const DiscordIntegration(),
    required this.createdAt,
    this.updatedAt,
  });

  factory IntegrationModel.fromJson(Map<String, dynamic> json) {
    return IntegrationModel(
      id: json['id'],
      telegram: TelegramIntegration.fromJson(
        json['telegram'] ?? {},
      ),
      mattermost: MattermostIntegration.fromJson(
        json['mattermost'] ?? {},
      ),
      discord: DiscordIntegration.fromJson(
        json['discord'] ?? {},
      ),
      createdAt: json['createdAt'] ?? 0,
      updatedAt: json['updatedAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'telegram': telegram.toJson(),
      'mattermost': mattermost.toJson(),
      'discord': discord.toJson(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}

class UpdateIntegration {
  final TelegramIntegration? telegram;
  final MattermostIntegration? mattermost;
  final DiscordIntegration? discord;

  UpdateIntegration({
    this.telegram,
    this.mattermost,
    this.discord,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {};
    if (telegram != null) {
      data['telegram'] = telegram!.toJson();
    }
    if (mattermost != null) {
      data['mattermost'] = mattermost!.toJson();
    }
    if (discord != null) {
      data['discord'] = discord!.toJson();
    }
    return data;
  }
}
