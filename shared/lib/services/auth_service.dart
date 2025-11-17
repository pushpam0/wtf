import '../models/user.dart';

abstract class AuthService {
  Future<User?> currentUser();
  Future<User> login({required String email, required String role});
  Future<void> logout();
}
