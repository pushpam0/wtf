export 'call_client_stub.dart' if (dart.library.io) 'call_client_mobile.dart';

abstract class CallClient {
  Future<void> init();
  Future<bool> join({required String token, required String userName});
  Future<void> leave();
  Future<void> toggleMic();
  Future<void> toggleCam();
  Stream<CallState> get state$;
}

class CallState {
  final bool joined;
  final bool micOn;
  final bool camOn;
  final List<String> participants; // names only for demo
  const CallState({
    required this.joined,
    required this.micOn,
    required this.camOn,
    required this.participants,
  });
}
