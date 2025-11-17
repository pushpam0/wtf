import '../models/call_request.dart';
import '../models/room_meta.dart';

abstract class CallService {
  Stream<List<CallRequest>> watchRequests(String userId);
  Future<CallRequest> createRequest(CallRequest req);
  Future<CallRequest> updateStatus(String id, String status, {String? reason});
  Future<RoomMeta> createOrGetRoom(String callRequestId);
  Future<String> fetchHmsToken({required String userId, required String role});
}
