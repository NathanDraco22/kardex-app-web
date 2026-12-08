class DiscordIntegration {
  final bool isActive;
  final String reportWebhookUrl;
  final String adjustmentWebhookUrl;

  const DiscordIntegration({
    this.isActive = false,
    this.reportWebhookUrl = "",
    this.adjustmentWebhookUrl = "",
  });

  factory DiscordIntegration.fromJson(Map<String, dynamic> json) {
    return DiscordIntegration(
      isActive: json['isActive'] ?? false,
      reportWebhookUrl: json['reportWebhookUrl'] ?? "",
      adjustmentWebhookUrl: json['adjustmentWebhookUrl'] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isActive': isActive,
      'reportWebhookUrl': reportWebhookUrl,
      'adjustmentWebhookUrl': adjustmentWebhookUrl,
    };
  }

  DiscordIntegration copyWith({
    bool? isActive,
    String? reportWebhookUrl,
    String? adjustmentWebhookUrl,
  }) {
    return DiscordIntegration(
      isActive: isActive ?? this.isActive,
      reportWebhookUrl: reportWebhookUrl ?? this.reportWebhookUrl,
      adjustmentWebhookUrl: adjustmentWebhookUrl ?? this.adjustmentWebhookUrl,
    );
  }
}
