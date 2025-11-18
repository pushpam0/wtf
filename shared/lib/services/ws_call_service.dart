import 'dart:async';
import 'dart:convert';
import '../models/call_request.dart';
import '../models/room_meta.dart';
import 'call_service.dart';
import 'chat_service.dart';
import 'hms_call_service.dart';
import 'realtime_bus.dart';
import '../models/message.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;

/// WebSocket-backed CallService for local-first demo.
/// Uses RealtimeBus to broadcast call request lifecycle events across apps.
class WsCallService implements CallService {
  final RealtimeBus bus;
  final HmsCallApi hms;
  final ChatService chat; // to inject system messages on approval/decline

  final _reqs = <CallRequest>[];
  final _ctrl = StreamController<List<CallRequest>>.broadcast();
  final _loaded = <String>{};
  final _pollers = <String, Timer>{};

  WsCallService(this.bus, this.hms, this.chat) {
    bus.stream.listen((event) async {
      switch (event['type']) {
        case 'call_request':
          _upsert(
            CallRequest(
              id: event['id'] as String,
              memberId: event['memberId'] as String,
              trainerId: event['trainerId'] as String,
              requestedAt: DateTime.fromMillisecondsSinceEpoch(
                event['serverTs'] as int,
              ),
              scheduledFor: DateTime.fromMillisecondsSinceEpoch(
                event['scheduledFor'] as int,
              ),
              note: (event['note'] as String?) ?? '',
              status: event['status'] as String? ?? 'pending',
            ),
          );
          break;
        case 'call_status':
          final id = event['id'] as String;
          final idx = _reqs.indexWhere((r) => r.id == id);
          if (idx != -1) {
            final old = _reqs[idx];
            final status = event['status'] as String;
            final updated = old.copyWith(status: status);
            _reqs[idx] = updated;
            _emit();
            // system message into chat
            final chatId = _chatId(old.memberId, old.trainerId);
            if (status == 'approved') {
              final dt = updated.scheduledFor;
              final when = _fmt(dt);
              await chat.send(
                Message(
                  id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
                  chatId: chatId,
                  senderId: old.trainerId,
                  receiverId: old.memberId,
                  text: 'Call approved for $when.',
                  createdAt: DateTime.now(),
                  status: 'sent',
                ),
              );
            } else if (status == 'declined') {
              final reason =
                  (event['reason'] as String?) ?? 'No reason provided';
              await chat.send(
                Message(
                  id: 'sys_${DateTime.now().millisecondsSinceEpoch}',
                  chatId: chatId,
                  senderId: old.trainerId,
                  receiverId: old.memberId,
                  text: 'Call request declined. Reason: $reason.',
                  createdAt: DateTime.now(),
                  status: 'sent',
                ),
              );
            }
          }
          break;
      }
    });
  }

  @override
  Stream<List<CallRequest>> watchRequests(String userId) {
    final out = StreamController<List<CallRequest>>.broadcast();

    // Seed from server memory on first watch for this user (so Trainer sees existing pendings)
    if (!_loaded.contains(userId)) {
      _loaded.add(userId);
      () async {
        try {
          final raw = await hms.fetchRequests(userId: userId);
          for (final m in raw) {
            final id =
                (m['id'] ??
                        m['callRequestId'] ??
                        'cr_${DateTime.now().millisecondsSinceEpoch}')
                    .toString();
            final req = CallRequest(
              id: id,
              memberId: (m['memberId'] ?? '').toString(),
              trainerId: (m['trainerId'] ?? '').toString(),
              requestedAt: DateTime.fromMillisecondsSinceEpoch(
                (m['serverTs'] is int)
                    ? (m['serverTs'] as int)
                    : DateTime.now().millisecondsSinceEpoch,
              ),
              scheduledFor: DateTime.fromMillisecondsSinceEpoch(
                m['scheduledFor'] as int,
              ),
              note: (m['note'] as String?) ?? '',
              status: (m['status'] as String?) ?? 'pending',
            );
            _upsert(req);
          }
        } catch (_) {
          // ignore initial load errors
        }
      }();
    }

    out.add(_filterFor(userId));
    final sub = _ctrl.stream.listen((_) => out.add(_filterFor(userId)));
    out.onCancel = () => sub.cancel();

    // Lightweight polling to backfill any missed WS events (e.g., first subscribe race)
    _pollers[userId] ??= Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final raw = await hms.fetchRequests(userId: userId);
        for (final m in raw) {
          final id =
              (m['id'] ??
                      m['callRequestId'] ??
                      'cr_${DateTime.now().millisecondsSinceEpoch}')
                  .toString();
          final req = CallRequest(
            id: id,
            memberId: (m['memberId'] ?? '').toString(),
            trainerId: (m['trainerId'] ?? '').toString(),
            requestedAt: DateTime.fromMillisecondsSinceEpoch(
              (m['serverTs'] is int)
                  ? (m['serverTs'] as int)
                  : DateTime.now().millisecondsSinceEpoch,
            ),
            scheduledFor: DateTime.fromMillisecondsSinceEpoch(
              m['scheduledFor'] as int,
            ),
            note: (m['note'] as String?) ?? '',
            status: (m['status'] as String?) ?? 'pending',
          );
          _upsert(req);
        }
      } catch (_) {
        // ignore
      }
    });

    return out.stream;
  }

  List<CallRequest> _filterFor(String userId) {
    return _reqs
        .where((r) => r.memberId == userId || r.trainerId == userId)
        .toList()
      ..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));
  }

  @override
  Future<CallRequest> createRequest(CallRequest req) async {
    final id = req.id?.isNotEmpty == true
        ? req.id!
        : 'cr_${DateTime.now().millisecondsSinceEpoch}';
    final payload = {
      'type': 'call_request',
      'id': id,
      'memberId': req.memberId,
      'trainerId': req.trainerId,
      'scheduledFor': req.scheduledFor.millisecondsSinceEpoch,
      'note': req.note ?? '',
      'status': 'pending',
    };
    // print('[SCHEDULE] sending call_request → $payload');
    bus.send(payload);
    // Dev fallback: also POST to token_server /emit so server memory and broadcast update even if WS connect is late
    try {
      final uri = Uri.parse('${hms.baseUrl}/emit');
      await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );
    } catch (_) {
      // ignore
    }
    final created = req.copyWith(id: id, status: 'pending');
    _upsert(created);
    return created;
  }

  @override
  Future<CallRequest> updateStatus(
    String id,
    String status, {
    String? reason,
  }) async {
    // Conflict check when approving: same trainer/time already approved
    if (status == 'approved') {
      final req = _reqs.firstWhere(
        (r) => r.id == id,
        orElse: () => throw StateError('Request not found'),
      );
      final conflict = _reqs.any(
        (r) =>
            r.id != id &&
            r.trainerId == req.trainerId &&
            r.status == 'approved' &&
            r.scheduledFor.isAtSameMomentAs(req.scheduledFor),
      );
      if (conflict) {
        throw StateError('Slot already approved for this time');
      }
    }
    bus.send({
      'type': 'call_status',
      'id': id,
      'status': status,
      if (reason != null) 'reason': reason,
    });
    final idx = _reqs.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _reqs[idx] = _reqs[idx].copyWith(status: status);
      _emit();
    }
    return _reqs.firstWhere((r) => r.id == id);
  }

  @override
  Future<RoomMeta> createOrGetRoom(String callRequestId) async {
    final map = await hms.createOrGetRoom(callRequestId: callRequestId);
    final id =
        (map['id'] ??
                map['room_id'] ??
                map['hmsRoomId'] ??
                'room_${DateTime.now().millisecondsSinceEpoch}')
            .toString();
    return RoomMeta(
      id: 'rm_$callRequestId',
      callRequestId: callRequestId,
      hmsRoomId: id,
      hmsRoleMember: 'member',
      hmsRoleTrainer: 'trainer',
    );
  }

  @override
  Future<String> fetchHmsToken({
    required String userId,
    required String role,
  }) async {
    return hms.fetchToken(userId: userId, role: role);
  }

  void _upsert(CallRequest r) {
    final idx = _reqs.indexWhere((e) => e.id == r.id);
    if (idx == -1) {
      _reqs.add(r);
    } else {
      final existing = _reqs[idx];
      // Never downgrade a terminal/non-pending status back to pending due to late polling
      final mergedStatus =
          (existing.status != 'pending' && r.status == 'pending')
          ? existing.status
          : r.status;
      _reqs[idx] = r.copyWith(status: mergedStatus);
    }
    _emit();
  }

  void _emit() => _ctrl.add(List.unmodifiable(_reqs));

  String _chatId(String a, String b) {
    final ids = [a, b]..sort();
    return ids.join('_');
  }

  String _fmt(DateTime dt) {
    final df = DateFormat('MMM d, h:mm a');
    return df.format(dt);
  }
}
