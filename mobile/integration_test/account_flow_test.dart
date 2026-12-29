import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sthavya_mobile/app/sthavya_app.dart';
import 'package:sthavya_mobile/features/auth/data/secure_auth_storage.dart';
import 'package:sthavya_mobile/features/auth/data/supabase_auth_repository.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'local owner account can sign in, switch modes and request reset',
    (tester) async {
      const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
      const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
      final backendUri = Uri.parse(supabaseUrl);
      if (!{'10.0.2.2', '127.0.0.1', 'localhost'}.contains(backendUri.host)) {
        throw StateError('Account-flow smoke test must use local Supabase.');
      }
      if (supabaseAnonKey.isEmpty) {
        throw StateError('Pass the local Supabase anon key with dart-define.');
      }

      final authStorage = SecureAuthStorage(
        const FlutterSecureStorage(),
        'sthavya.auth.session',
      );
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
        authOptions: FlutterAuthClientOptions(
          localStorage: authStorage,
          pkceAsyncStorage: authStorage,
        ),
      );
      await tester.pumpWidget(
        SthavyaApp(
          authRepository: SupabaseAuthRepository(Supabase.instance.client),
          listingDraftRepository: _EmptyListingDraftRepository(),
        ),
      );
      await tester.pumpAndSettle();

      final email =
          'demo-m04-${DateTime.now().microsecondsSinceEpoch}@sthavya.invalid';
      const password = 'SthavyaDemo123!';

      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      await _enter(tester, const Key('register-name'), 'DEMO M04 Owner');
      await _enter(tester, const Key('auth-email'), email);
      await _enter(tester, const Key('auth-password'), password);
      await tester.tap(find.byKey(const Key('register-account-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Owner').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Owner dashboard'), findsOneWidget);

      await tester.tap(find.byKey(const Key('switch-account-mode')));
      await tester.pumpAndSettle();
      expect(find.text('Driver dashboard'), findsOneWidget);
      await tester.tap(find.byKey(const Key('switch-account-mode')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open-profile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await _enter(tester, const Key('auth-email'), email);
      await _enter(tester, const Key('auth-password'), password);
      await tester.tap(find.text('Sign in').last);
      await tester.pumpAndSettle();
      expect(find.text('Owner dashboard'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-profile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      await _enter(tester, const Key('auth-email'), email);
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'If an account exists for that email, a reset link has been sent.',
        ),
        findsOneWidget,
      );
    },
  );
}

Future<void> _enter(WidgetTester tester, Key field, String value) async {
  await tester.ensureVisible(find.byKey(field));
  await tester.enterText(find.byKey(field), value);
}

class _EmptyListingDraftRepository implements ListingDraftRepository {
  @override
  Future<ListingDraftPage> listOwnerDrafts({
    int limit = 20,
    int offset = 0,
  }) async => const ListingDraftPage(drafts: [], nextOffset: null);

  @override
  Future<ListingDraft> getOwnerDraft(String id) =>
      throw UnimplementedError('The account-flow test does not load drafts.');

  @override
  Future<ListingDraft> saveDraft({
    String? id,
    required ListingDraftInput input,
  }) => throw UnimplementedError('The account-flow test does not save drafts.');

  @override
  Future<ListingPhoto> addPhoto({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required int displayOrder,
  }) =>
      throw UnimplementedError('The account-flow test does not upload photos.');

  @override
  Future<void> deletePhoto({
    required String listingId,
    required String photoId,
    required String storagePath,
  }) =>
      throw UnimplementedError('The account-flow test does not delete photos.');

  @override
  Future<ListingDocument> addDocument({
    required String listingId,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required String documentType,
  }) => throw UnimplementedError(
    'The account-flow test does not upload documents.',
  );

  @override
  Future<void> deleteDocument({
    required String listingId,
    required String documentId,
    required String storagePath,
  }) => throw UnimplementedError(
    'The account-flow test does not delete documents.',
  );

  @override
  Future<ListingDraft> submitListing({
    required String listingId,
    required bool authorityDeclared,
  }) => throw UnimplementedError(
    'The account-flow test does not submit listings.',
  );
}
