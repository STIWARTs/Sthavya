import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sthavya_mobile/features/auth/data/auth_repository.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';

const authRedirectUri = 'sthavya://auth-callback';

class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<AuthSessionUpdate> get authStateChanges =>
      _client.auth.onAuthStateChange.asyncMap((change) async {
        final user = change.session?.user;
        if (user == null) {
          return const AuthSessionUpdate(account: null);
        }

        return AuthSessionUpdate(
          account: await _loadAccount(user.id, user.email ?? ''),
          isPasswordRecovery: change.event == AuthChangeEvent.passwordRecovery,
        );
      });

  @override
  Future<AuthSessionUpdate> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const AuthSessionUpdate(account: null);
    }

    return AuthSessionUpdate(
      account: await _loadAccount(user.id, user.email ?? ''),
    );
  }

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: authRedirectUri,
      data: {
        'full_name': fullName.trim(),
        'account_type': accountType.name.toUpperCase(),
      },
    );
    return response.session != null;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> requestPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email, redirectTo: authRedirectUri);

  @override
  Future<void> updatePassword(String password) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  @override
  Future<AuthAccount> enableOwnerMode() async {
    await _client.rpc<String>('enable_owner_mode');
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in again.');
    }
    return _loadAccount(user.id, user.email ?? '');
  }

  Future<AuthAccount> _loadAccount(String id, String email) async {
    final profile = await _client
        .from('profiles')
        .select('account_type, full_name, avatar_key')
        .eq('id', id)
        .single();

    final accountType = switch (profile['account_type']) {
      'DRIVER' => AccountType.driver,
      'OWNER' => AccountType.owner,
      _ => throw const UnsupportedMobileAccountException(),
    };

    return AuthAccount(
      id: id,
      email: email,
      fullName: profile['full_name'] as String,
      accountType: accountType,
      avatarKey: profile['avatar_key'] as String?,
    );
  }
}
