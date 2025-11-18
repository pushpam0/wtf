import 'dart:async';
import 'call_client.dart';

class StubCallClient implements CallClient {
  final _state = StreamController<CallState>.broadcast();
  CallState _current = const CallState(
    joined: false,
    micOn: true,
    camOn: true,
    participants: [],
  );

  @override
  Future<void> init() async {}

  @override
  Stream<CallState> get state$ => _state.stream;

  void _emit() => _state.add(_current);

  @override
  Future<bool> join({required String token, required String userName}) async {
    // Simulate join success
    _current = CallState(
      joined: true,
      micOn: true,
      camOn: true,
      participants: [userName],
    );
    _emit();
    return true;
  }

  @override
  Future<void> leave() async {
    _current = const CallState(
      joined: false,
      micOn: true,
      camOn: true,
      participants: [],
    );
    _emit();
  }

  @override
  Future<void> toggleMic() async {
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
    _current = CallState(
      joined: _current.joined,
      micOn: _current.micOn,
      camOn: !_current.camOn,
      participants: _current.participants,
    );
    _emit();
  }
}

// Factory exposed via conditional export (call_client.dart)
CallClient createCallClient() => StubCallClient();
