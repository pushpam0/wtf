import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'package:uuid/uuid.dart';

// Seeded users
final currentUserProvider = Provider<User>((ref) {
  return const User(
    id: 'dk',
    role: 'member',
    name: 'DK',
    email: 'dk@example.com',
    avatarUrl: null,
    assignedTrainerId: 'aarav',
  );
});

final peerUserProvider = Provider<User>((ref) {
  return const User(
    id: 'aarav',
    role: 'trainer',
    name: 'Aarav (Lead Trainer)',
    email: 'aarav@example.com',
  );
});

final chatIdProvider = Provider<String>((ref) {
  final me = ref.watch(currentUserProvider);
  final peer = ref.watch(peerUserProvider);
  final ids = [me.id, peer.id]..sort();
  return ids.join('_');
});

// Realtime bus (WS)
final busProvider = Provider<RealtimeBus>((ref) {
  final host = kIsWeb ? 'localhost' : '127.0.0.1';
  final bus = RealtimeBus('ws://$host:4000/ws');
  // fire-and-forget connect
  bus.connect();
  ref.onDispose(() => bus.dispose());
  return bus;
});

final chatServiceProvider = Provider<ChatService>((ref) {
  final bus = ref.watch(busProvider);
  return ChatWsService(bus);
});

final callServiceProvider = Provider<CallService>((ref) {
  final bus = ref.watch(busProvider);
  final hms = ref.watch(hmsApiProvider);
  final chat = ref.watch(chatServiceProvider);
  return WsCallService(bus, hms, chat);
});

final uuidProvider = Provider<Uuid>((ref) => const Uuid());

// 100ms token/room API
final hmsApiProvider = Provider<HmsCallApi>((ref) {
  final host = kIsWeb ? 'localhost' : '127.0.0.1';
  return HmsCallApi('http://$host:4000');
});

// Call client (web uses stub for now; mobile can switch to MobileCallClient)
final callClientProvider = Provider<CallClient>((ref) => createCallClient());
