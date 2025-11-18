class CallRequest {
  final String id;
  final String memberId;
  final String trainerId;
  final DateTime requestedAt;
  final DateTime scheduledFor;
  final String note; // <= 140 chars
  final String status; // pending|approved|declined|cancelled
  const CallRequest({
    required this.id,
    required this.memberId,
    required this.trainerId,
    required this.requestedAt,
    required this.scheduledFor,
    required this.note,
    required this.status,
  });

  CallRequest copyWith({
    String? id,
    String? memberId,
    String? trainerId,
    DateTime? requestedAt,
    DateTime? scheduledFor,
    String? note,
    String? status,
  }) {
    return CallRequest(
      id: id ?? this.id,
      memberId: memberId ?? this.memberId,
      trainerId: trainerId ?? this.trainerId,
      requestedAt: requestedAt ?? this.requestedAt,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      note: note ?? this.note,
      status: status ?? this.status,
    );
  }

  factory CallRequest.fromJson(Map<String, dynamic> j) => CallRequest(
    id: j['id'] as String,
    memberId: j['memberId'] as String,
    trainerId: j['trainerId'] as String,
    requestedAt: DateTime.parse(j['requestedAt'] as String),
    scheduledFor: DateTime.parse(j['scheduledFor'] as String),
    note: j['note'] as String,
    status: j['status'] as String,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'memberId': memberId,
    'trainerId': trainerId,
    'requestedAt': requestedAt.toIso8601String(),
    'scheduledFor': scheduledFor.toIso8601String(),
    'note': note,
    'status': status,
  };
}
