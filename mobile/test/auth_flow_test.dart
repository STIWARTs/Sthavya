import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sthavya_mobile/app/sthavya_app.dart';
import 'package:sthavya_mobile/features/auth/data/auth_repository.dart';
import 'package:sthavya_mobile/features/auth/domain/auth_account.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';

void main() {
  testWidgets(
    'owner can use driver mode, sign out, sign in and request reset',
    (tester) async {
      final repository = _FakeAuthRepository();
      addTearDown(repository.dispose);
      await tester.pumpWidget(
        SthavyaApp(
          authRepository: repository,
          listingDraftRepository: _FakeListingDraftRepository(),
          useSystemFont: true,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('register-name')),
        'Demo Owner',
      );
      await tester.enterText(
        find.byKey(const Key('auth-email')),
        'owner@example.test',
      );
      await tester.enterText(
        find.byKey(const Key('auth-password')),
        'DemoPassword123',
      );
      await tester.tap(find.byKey(const Key('register-account-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Owner').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Owner dashboard'), findsOneWidget);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Owner account'), findsOneWidget);
      await tester.tap(find.text('About STHAVYA'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Demo build. Bays, reviews and bookings are sample data. No payments are taken.',
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('switch-account-mode')));
      await tester.pumpAndSettle();
      expect(find.text('Search'), findsWidgets);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('switch-account-mode')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth-submit')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('auth-email')),
        'owner@example.test',
      );
      await tester.enterText(
        find.byKey(const Key('auth-password')),
        'DemoPassword123',
      );
      await tester.ensureVisible(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Owner dashboard'), findsOneWidget);
      expect(repository.signInCalls, 1);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('auth-email')),
        'owner@example.test',
      );
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();

      expect(repository.passwordResetRequested, isTrue);
      expect(
        find.text(
          'If an account exists for that email, a reset link has been sent.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('password recovery session allows choosing a new password', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      SthavyaApp(
        authRepository: repository,
        listingDraftRepository: _FakeListingDraftRepository(),
        useSystemFont: true,
      ),
    );
    await tester.pumpAndSettle();

    repository.emitRecovery();
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('new-password')),
      'UpdatedPassword123',
    );
    await tester.tap(find.text('Update password'));
    await tester.pumpAndSettle();

    expect(repository.passwordUpdated, isTrue);
    expect(find.text('Search'), findsWidgets);
  });

  testWidgets('sign-in validates required credentials before calling auth', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      SthavyaApp(
        authRepository: repository,
        listingDraftRepository: _FakeListingDraftRepository(),
        useSystemFont: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(repository.signInCalls, 0);
  });
}

class _FakeAuthRepository implements AuthRepository {
  final _authChanges = StreamController<AuthSessionUpdate>.broadcast(
    sync: true,
  );
  final Map<String, ({String password, AuthAccount account})> _accounts = {};
  AuthSessionUpdate _current = const AuthSessionUpdate(account: null);
  int signInCalls = 0;
  bool passwordResetRequested = false;
  bool passwordUpdated = false;

  @override
  Stream<AuthSessionUpdate> get authStateChanges => _authChanges.stream;

  @override
  Future<AuthSessionUpdate> restoreSession() async => _current;

  @override
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
  }) async {
    final account = AuthAccount(
      id: email,
      email: email,
      fullName: fullName,
      accountType: accountType,
    );
    _accounts[email] = (password: password, account: account);
    _emit(AuthSessionUpdate(account: account));
    return true;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    final registered = _accounts[email];
    if (registered == null || registered.password != password) {
      throw StateError('Unexpected fake sign-in credentials.');
    }
    _emit(AuthSessionUpdate(account: registered.account));
  }

  @override
  Future<void> signOut() async {
    _emit(const AuthSessionUpdate(account: null));
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    passwordResetRequested = true;
  }

  @override
  Future<void> updatePassword(String password) async {
    passwordUpdated = true;
    _emit(
      AuthSessionUpdate(
        account: const AuthAccount(
          id: 'demo-driver',
          email: 'driver@example.test',
          fullName: 'Demo Driver',
          accountType: AccountType.driver,
        ),
      ),
    );
  }

  @override
  Future<AuthAccount> enableOwnerMode() async {
    const upgraded = AuthAccount(
      id: 'demo-driver',
      email: 'driver@example.test',
      fullName: 'Demo Driver',
      accountType: AccountType.owner,
    );
    _emit(const AuthSessionUpdate(account: upgraded));
    return upgraded;
  }

  void emitRecovery() {
    _emit(
      const AuthSessionUpdate(
        account: AuthAccount(
          id: 'demo-driver',
          email: 'driver@example.test',
          fullName: 'Demo Driver',
          accountType: AccountType.driver,
        ),
        isPasswordRecovery: true,
      ),
    );
  }

  void _emit(AuthSessionUpdate update) {
    _current = update;
    _authChanges.add(update);
  }

  Future<void> dispose() => _authChanges.close();
}

class _FakeListingDraftRepository implements ListingDraftRepository {
  @override
  Future<ListingDraftPage> listOwnerDrafts({
    int limit = 20,
    int offset = 0,
  }) async => const ListingDraftPage(drafts: [], nextOffset: null);

  @override
  Future<ListingDraft> getOwnerDraft(String id) =>
      throw UnimplementedError('The auth flow does not load listing drafts.');

  @override
  Future<ListingDraft> saveDraft({
    String? id,
    required ListingDraftInput input,
  }) => throw UnimplementedError('The auth flow does not save listing drafts.');

  @override
  Future<ListingPhoto> addPhoto({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required int displayOrder,
  }) => throw UnimplementedError('The auth flow does not upload photos.');

  @override
  Future<void> deletePhoto({
    required String listingId,
    required String photoId,
    required String storagePath,
  }) => throw UnimplementedError('The auth flow does not delete photos.');

  @override
  Future<ListingDocument> addDocument({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required String documentType,
  }) => throw UnimplementedError('The auth flow does not upload documents.');

  @override
  Future<void> deleteDocument({
    required String listingId,
    required String documentId,
    required String storagePath,
  }) => throw UnimplementedError('The auth flow does not delete documents.');

  @override
  Future<ListingDraft> submitListing({
    required String listingId,
    required bool authorityDeclared,
  }) => throw UnimplementedError('The auth flow does not submit listings.');
}
