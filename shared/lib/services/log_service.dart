import '../models/session_log.dart';

abstract class LogService {
  Stream<List<SessionLog>> watchLogs(String userId);
  Future<SessionLog> create(SessionLog log);
}
