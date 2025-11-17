class SessionLog {
  final String id;
  final String memberId;
  final String trainerId;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSec;
  final int? rating;
  final String? trainerNotes;
  final String? memberNotes;
  const SessionLog({
    required this.id,
    required this.memberId,
    required this.trainerId,
    required this.startedAt,
    required this.endedAt,
    required this.durationSec,
    this.rating,
    this.trainerNotes,
    this.memberNotes,
  });
  factory SessionLog.fromJson(Map<String, dynamic> j) => SessionLog(
    id: j['id'] as String,
    memberId: j['memberId'] as String,
    trainerId: j['trainerId'] as String,
    startedAt: DateTime.parse(j['startedAt'] as String),
    endedAt: DateTime.parse(j['endedAt'] as String),
    durationSec: j['durationSec'] as int,
    rating: j['rating'] as int?,
    trainerNotes: j['trainerNotes'] as String?,
    memberNotes: j['memberNotes'] as String?,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'memberId': memberId,
    'trainerId': trainerId,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'durationSec': durationSec,
    'rating': rating,
    'trainerNotes': trainerNotes,
    'memberNotes': memberNotes,
  };
}
