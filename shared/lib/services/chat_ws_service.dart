import 'dart:async';
import 'package:shared/shared.dart';

class ChatWsService implements ChatService {
  final RealtimeBus bus;
  final _messages = <Message>[];
  final _controller = StreamController<List<Message>>.broadcast();
  final _seen = <String>{};

  ChatWsService(this.bus) {
    bus.stream.listen((event) {
      if (event['type'] == 'chat') {
        final id = event['id'] as String;
        if (_seen.contains(id)) return; // ignore echo/dupes
        _seen.add(id);
        final msg = Message(
          id: id,
          chatId: event['chatId'] as String,
          senderId: event['senderId'] as String,
          receiverId: event['receiverId'] as String,
          text: event['text'] as String,
          createdAt: (event['serverTs'] is int)
              ? DateTime.fromMillisecondsSinceEpoch(event['serverTs'] as int)
              : DateTime.now(),
          status: 'sent',
        );
        if (!_messages.any((m) => m.id == id)) {
          _messages.add(msg);
        }
        _controller.add(List.unmodifiable(_messages));
      }
    });
  }

  @override
  Future<Message> send(Message message) async {
    // optimistic update; mark id as seen to ignore echo from bus
    if (!_seen.contains(message.id)) _seen.add(message.id);
    if (!_messages.any((m) => m.id == message.id)) {
      _messages.add(message);
      _controller.add(List.unmodifiable(_messages));
    }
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
