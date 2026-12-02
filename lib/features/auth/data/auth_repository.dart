abstract class AuthRepository {
  Future<void> signUp({required String email, required String password});
  Future<String> signIn({required String email, required String password});
  Future<void> signOut();
  Future<String?> getCurrentRole();
}