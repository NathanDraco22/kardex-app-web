class MattermostIntegration {
  final bool isActive;
  final String url;
  final String botToken;
  final String reportId;
  final String adjustmentId;

  const MattermostIntegration({
    this.isActive = false,
    this.url = "",
    this.botToken = "",
    this.reportId = "",
    this.adjustmentId = "",
  });

  factory MattermostIntegration.fromJson(Map<String, dynamic> json) {
    return MattermostIntegration(
      isActive: json['isActive'] ?? false,
      url: json['url'] ?? "",
      botToken: json['botToken'] ?? "",
      reportId: json['reportId'] ?? "",
      adjustmentId: json['adjustmentId'] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isActive': isActive,
      'url': url,
      'botToken': botToken,
      'reportId': reportId,
      'adjustmentId': adjustmentId,
    };
  }

  MattermostIntegration copyWith({
    bool? isActive,
    String? url,
    String? botToken,
    String? reportId,
    String? adjustmentId,
  }) {
    return MattermostIntegration(
      isActive: isActive ?? this.isActive,
      url: url ?? this.url,
      botToken: botToken ?? this.botToken,
      reportId: reportId ?? this.reportId,
      adjustmentId: adjustmentId ?? this.adjustmentId,
    );
  }
}
