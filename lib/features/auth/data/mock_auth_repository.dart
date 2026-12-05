import 'auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  @override
  Future<void> signUp({required String email, required String password}) async {
    await Future.delayed(const Duration(seconds: 1));
    if (email == 'exists@test.com') {
      throw Exception('Email already registered');
    }
  }

  @override
  Future<String> signIn({required String email, required String password}) async {
    await Future.delayed(const Duration(seconds: 1));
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
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<String?> getCurrentRole() async {
    return null; 
  }
}