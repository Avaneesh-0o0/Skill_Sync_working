class ConnectRequest {
  final int connectionId;
  final int fromUserId;
  final String fromName;
  final String? fromPhoto;
  final String? classYear;
  final String? college;
  final DateTime createdAt;

  ConnectRequest({
    required this.connectionId,
    required this.fromUserId,
    required this.fromName,
    this.fromPhoto,
    this.classYear,
    this.college,
    required this.createdAt,
  });

  factory ConnectRequest.fromJson(Map<String, dynamic> json) {
    return ConnectRequest(
      connectionId: json['connection_id'] as int,
      fromUserId: json['from_user_id'] as int,
      fromName: json['from_name'] ?? '',
      fromPhoto: json['from_photo'],
      classYear: json['class_year'],
      college: json['college'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
