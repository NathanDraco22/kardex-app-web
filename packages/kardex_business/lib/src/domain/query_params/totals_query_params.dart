class TotalsQueryParams {
  String? branchId;
  List<String>? branchIds;
  DateTime? startDate;
  DateTime? endDate;
  String? userId;
  bool includeBranchBreakdown = false;

  Map<String, String> toMap() {
    final Map<String, String> map = {};
    if (branchId != null) {
      map['branchId'] = branchId!;
    }
    if (branchIds != null && branchIds!.isNotEmpty) {
      map['branchIds'] = branchIds!.join(',');
    }
    if (startDate != null) {
      map['startDate'] = startDate!.millisecondsSinceEpoch.toString();
    }
    if (endDate != null) {
      map['endDate'] = endDate!.millisecondsSinceEpoch.toString();
    }
    if (userId != null) {
      map['userId'] = userId!;
    }
    if (includeBranchBreakdown) {
      map['includeBranchBreakdown'] = 'true';
    }
    return map;
  }
}
