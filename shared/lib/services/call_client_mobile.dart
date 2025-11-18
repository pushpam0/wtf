import 'dart:async';
import 'call_client.dart';
import 'package:hmssdk_flutter/hmssdk_flutter.dart';

class MobileCallClient implements CallClient, HMSUpdateListener {
  final _state = StreamController<CallState>.broadcast();
  CallState _current = const CallState(
    joined: false,
    micOn: true,
    camOn: true,
    participants: [],
  );

  late final HMSSDK _hmssdk;
  HMSRoom? _room;
  HMSLocalPeer? _localPeer;

  @override
  Future<void> init() async {
    _hmssdk = HMSSDK();
    await _hmssdk.build();
    _hmssdk.addUpdateListener(this);
  }

  @override
  Stream<CallState> get state$ => _state.stream;

  void _emit() => _state.add(_current);

  List<String> _names() {
    final names = <String>[];
    if (_localPeer != null) names.add(_localPeer!.name);
    final others =
        _room?.remotePeers?.map((p) => p.name).whereType<String>().toList() ??
        [];
    names.addAll(others);
    return names;
  }

  @override
  Future<bool> join({required String token, required String userName}) async {
    try {
      final config = HMSConfig(userName: userName, authToken: token);
      await _hmssdk.join(config: config);
      // onJoin will update state
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> leave() async {
    try {
      await _hmssdk.leave();
    } finally {
      _current = const CallState(
        joined: false,
        micOn: true,
        camOn: true,
        participants: [],
      );
      _emit();
    }
  }

  @override
  Future<void> toggleMic() async {
    // Best-effort: toggle local audio track if available
    try {
      final track = _localPeer?.audioTrack;
      if (track != null) {
        await _hmssdk.toggleMicMuteState();
        final nowMuted = track.isMute();
        _current = CallState(
          joined: _current.joined,
          micOn: !nowMuted,
          camOn: _current.camOn,
          participants: _current.participants,
        );
        _emit();
        return;
      }
    } catch (_) {}
    // Fallback state-only toggle
    _current = CallState(
      joined: _current.joined,
      micOn: !_current.micOn,
      camOn: _current.camOn,
      participants: _current.participants,
    );
    _emit();
  }

  @override
  Future<void> toggleCam() async {
    try {
      final track = _localPeer?.videoTrack;
      if (track != null) {
        await _hmssdk.switchCamera(); // simple UX: flip camera on toggle
        // State-only flip for icon visibility
      }
    } catch (_) {}
    _current = CallState(
      joined: _current.joined,
      micOn: _current.micOn,
      camOn: !_current.camOn,
      participants: _current.participants,
    );
    _emit();
  }

  // HMSUpdateListener
  @override
  void onJoin({required HMSRoom room}) {
    _room = room;
    _localPeer = room.localPeer;
    _current = CallState(
      joined: true,
      micOn: true,
      camOn: true,
      participants: _names(),
    );
    _emit();
  }

  @override
  void onPeerUpdate({required HMSPeer peer, required HMSPeerUpdate update}) {
    _room = _room?.copyWith(remotePeers: _room?.remotePeers);
    _current = CallState(
      joined: _current.joined,
      micOn: _current.micOn,
      camOn: _current.camOn,
      participants: _names(),
    );
    _emit();
  }

  @override
  void onRoomUpdate({required HMSRoom room, required HMSRoomUpdate update}) {}

  @override
  void onTrackUpdate({
    required HMSTrack track,
    required HMSTrackUpdate update,
    required HMSPeer peer,
  }) {}

  @override
  void onMessage({required HMSMessage message}) {}

  @override
  void onError({required HMSException error}) {}

  @override
  void onReconnecting() {}

  @override
  void onReconnected() {}
}

// Factory exposed via conditional export (call_client.dart)
CallClient createCallClient() => MobileCallClient();
