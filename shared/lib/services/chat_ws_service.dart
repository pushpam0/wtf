import 'dart:async';
import 'package:shared/shared.dart';

class ChatWsService implements ChatService {
  final RealtimeBus bus;
  final _messages = <Message>[];
  final _controller = StreamController<List<Message>>.broadcast();

  ChatWsService(this.bus) {
    bus.stream.listen((event) {
      if (event['type'] == 'chat') {
        final msg = Message(
          id: event['id'] as String,
          chatId: event['chatId'] as String,
          senderId: event['senderId'] as String,
          receiverId: event['receiverId'] as String,
          text: event['text'] as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            event['serverTs'] as int,
          ),
          status: 'sent',
        );
        _messages.add(msg);
        _controller.add(List.unmodifiable(_messages));
      }
    });
  }

  @override
  Future<Message> send(Message message) async {
    _messages.add(message);
    _controller.add(List.unmodifiable(_messages));
    bus.send({
      'type': 'chat',
      'id': message.id,
      'chatId': message.chatId,
      'senderId': message.senderId,
      'receiverId': message.receiverId,
      'text': message.text,
    });
    return message;
  }

  @override
  Stream<List<Message>> watchConversation(String chatId) {
    final initial = _messages.where((m) => m.chatId == chatId).toList();
    final out = StreamController<List<Message>>.broadcast();
    out.add(initial);
    final sub = _controller.stream.listen((all) {
      out.add(all.where((m) => m.chatId == chatId).toList());
    });
    out.onCancel = () => sub.cancel();
    return out.stream;
  }

  @override
  Stream<List<Message>> watchChats(String userId) {
    // naive: all messages involving user
    final out = StreamController<List<Message>>.broadcast();
    out.add(
      _messages
          .where((m) => m.senderId == userId || m.receiverId == userId)
          .toList(),
    );
    final sub = _controller.stream.listen((all) {
      out.add(
        all
            .where((m) => m.senderId == userId || m.receiverId == userId)
            .toList(),
      );
    });
    out.onCancel = () => sub.cancel();
    return out.stream;
  }

  @override
  Future<void> markRead(String chatId, String userId) async {
    // no-op for now; could send read receipt event
  }
}
