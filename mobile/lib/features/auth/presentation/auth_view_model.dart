import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sthavya_mobile/features/auth/data/auth_repository.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;
  StreamSubscription<AuthSessionUpdate>? _authSubscription;
  AuthAccount? account;
  bool isInitialized = false;
  bool isBusy = false;
  bool isPasswordRecovery = false;
  String? errorMessage;
  String? noticeMessage;
  int _authChangeVersion = 0;

  Future<void> initialize() async {
    _authSubscription = _repository.authStateChanges.listen(
      _applySessionUpdate,
      onError: _handleStreamError,
    );

    final versionBeforeRestore = _authChangeVersion;
    try {
      final restoredSession = await _repository.restoreSession();
      if (versionBeforeRestore == _authChangeVersion) {
        _applySessionUpdate(restoredSession);
      }
    } on AuthException catch (error) {
      errorMessage = error.message;
    } on PostgrestException {
      errorMessage = 'Unable to load your profile. Please try again.';
    } on SocketException {
      errorMessage = 'Unable to connect. Check your internet connection.';
    } on UnsupportedMobileAccountException {
      errorMessage = 'This account cannot be used in the mobile app.';
    } finally {
      isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
  }) async {
    await _run(() async {
      final sessionCreated = await _repository.signUp(
        fullName: fullName,
        email: email,
        password: password,
        accountType: accountType,
      );
      if (!sessionCreated) {
        noticeMessage =
            'Check your email to confirm your account, then sign in.';
      }
    });
  }

  Future<void> signIn({required String email, required String password}) async {
    await _run(() => _repository.signIn(email: email, password: password));
  }

  Future<void> signOut() => _run(_repository.signOut);

  Future<void> requestPasswordReset(String email) async {
    await _run(() => _repository.requestPasswordReset(email));
    if (errorMessage == null) {
      noticeMessage =
          'If an account exists for that email, a reset link has been sent.';
      notifyListeners();
    }
  }

  Future<void> updatePassword(String password) async {
    await _run(() => _repository.updatePassword(password));
    if (errorMessage == null) {
      noticeMessage = 'Your password has been updated.';
      notifyListeners();
    }
  }

  Future<bool> enableOwnerMode() async {
    var upgraded = false;
    await _run(() async {
      account = await _repository.enableOwnerMode();
      upgraded = true;
    });
    return upgraded;
  }

  void clearMessages() {
    errorMessage = null;
    noticeMessage = null;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    errorMessage = null;
    noticeMessage = null;
    isBusy = true;
    notifyListeners();
    try {
      await action();
    } on AuthException catch (error) {
      errorMessage = error.message;
    } on PostgrestException {
      errorMessage = 'Unable to load your profile. Please try again.';
    } on SocketException {
      errorMessage = 'Unable to connect. Check your internet connection.';
    } on UnsupportedMobileAccountException {
      errorMessage = 'This account cannot be used in the mobile app.';
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  void _applySessionUpdate(AuthSessionUpdate update) {
    _authChangeVersion++;
    account = update.account;
    isPasswordRecovery = update.isPasswordRecovery;
    errorMessage = null;
    notifyListeners();
  }

  void _handleStreamError(Object error, StackTrace stackTrace) {
    if (error case AuthException()) {
      errorMessage = error.message;
    } else if (error case PostgrestException()) {
      errorMessage = 'Unable to load your profile. Please try again.';
    } else if (error case SocketException()) {
      errorMessage = 'Unable to connect. Check your internet connection.';
    } else if (error case UnsupportedMobileAccountException()) {
      errorMessage = 'This account cannot be used in the mobile app.';
    } else {
      Error.throwWithStackTrace(error, stackTrace);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }
}
