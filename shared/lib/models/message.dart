class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String receiverId;
  final String text;
  final DateTime createdAt;
  final String status; // sending|sent|read
  const Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.receiverId,
    required this.text,
    required this.createdAt,
    required this.status,
  });
  factory Message.fromJson(Map<String, dynamic> j) => Message(
    id: j['id'] as String,
    chatId: j['chatId'] as String,
    senderId: j['senderId'] as String,
    receiverId: j['receiverId'] as String,
    text: j['text'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    status: j['status'] as String,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'chatId': chatId,
    'senderId': senderId,
    'receiverId': receiverId,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
    'status': status,
  };
}
