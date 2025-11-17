import '../models/message.dart';

abstract class ChatService {
  Stream<List<Message>> watchChats(String userId);
  Stream<List<Message>> watchConversation(String chatId);
  Future<Message> send(Message message);
  Future<void> markRead(String chatId, String userId);
}
