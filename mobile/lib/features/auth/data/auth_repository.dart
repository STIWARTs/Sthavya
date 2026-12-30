import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';

abstract interface class AuthRepository {
  Stream<AuthSessionUpdate> get authStateChanges;

  Future<AuthSessionUpdate> restoreSession();

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> requestPasswordReset(String email);

  Future<void> updatePassword(String password);

  Future<AuthAccount> enableOwnerMode();
}
