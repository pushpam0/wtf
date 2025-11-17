class RoomMeta {
  final String id;
  final String callRequestId;
  final String hmsRoomId;
  final String hmsRoleMember;
  final String hmsRoleTrainer;
  const RoomMeta({
    required this.id,
    required this.callRequestId,
    required this.hmsRoomId,
    required this.hmsRoleMember,
    required this.hmsRoleTrainer,
  });
  factory RoomMeta.fromJson(Map<String, dynamic> j) => RoomMeta(
    id: j['id'] as String,
    callRequestId: j['callRequestId'] as String,
    hmsRoomId: j['hmsRoomId'] as String,
    hmsRoleMember: j['hmsRoleMember'] as String,
    hmsRoleTrainer: j['hmsRoleTrainer'] as String,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'callRequestId': callRequestId,
    'hmsRoomId': hmsRoomId,
    'hmsRoleMember': hmsRoleMember,
    'hmsRoleTrainer': hmsRoleTrainer,
  };
}
