class User {
  final String id;
  final String role; // trainer|member
  final String name;
  final String email;
  final String? avatarUrl;
  final String? assignedTrainerId;
  const User({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.assignedTrainerId,
  });
  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'] as String,
    role: j['role'] as String,
    name: j['name'] as String,
    email: j['email'] as String,
    avatarUrl: j['avatarUrl'] as String?,
    assignedTrainerId: j['assignedTrainerId'] as String?,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role,
    'name': name,
    'email': email,
    'avatarUrl': avatarUrl,
    'assignedTrainerId': assignedTrainerId,
  };
}
