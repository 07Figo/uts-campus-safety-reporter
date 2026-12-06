import 'auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  @override
  Future<void> signUp({required String email, required String password}) async {
    if (email == 'exists@test.com') {
      throw Exception('Email already registered');
    }
  }

  @override
  Future<String> signIn({required String email, required String password}) async {
    if (password == 'wrong') {
      throw Exception('Invalid login credentials');
    }
    if (email.contains('admin')) {
      return 'admin';
    }
    return 'student';
  }

  @override
  Future<void> signOut() async {
    // 没有任何延迟
  }

  @override
  Future<String?> getCurrentRole() async {
    return null; 
  }
}