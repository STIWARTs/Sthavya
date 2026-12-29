import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sthavya_mobile/app/sthavya_app.dart';
import 'package:sthavya_mobile/features/auth/data/secure_auth_storage.dart';
import 'package:sthavya_mobile/features/auth/data/supabase_auth_repository.dart';
import 'package:sthavya_mobile/features/listings/data/supabase_listing_draft_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('owner can create, reopen and update a local listing draft', (
    tester,
  ) async {
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
    const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    final backendUri = Uri.parse(supabaseUrl);
    if (!{'10.0.2.2', '127.0.0.1', 'localhost'}.contains(backendUri.host)) {
      throw StateError('Listing draft smoke test must use local Supabase.');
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
    final client = Supabase.instance.client;
    await tester.pumpWidget(
      SthavyaApp(
        authRepository: SupabaseAuthRepository(client),
        listingDraftRepository: SupabaseListingDraftRepository(client),
      ),
    );
    await tester.pumpAndSettle();

    final email =
        'demo-m05-${DateTime.now().microsecondsSinceEpoch}@sthavya.invalid';
    const password = 'SthavyaDemo123!';
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    await _enter(tester, const Key('register-name'), 'DEMO M05 Owner');
    await _enter(tester, const Key('auth-email'), email);
    await _enter(tester, const Key('auth-password'), password);
    await tester.tap(find.byKey(const Key('register-account-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Owner').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add-listing')));
    await tester.pumpAndSettle();
    await _enter(tester, const Key('listing-title'), 'DEMO M05 Bay');
    await _enter(tester, const Key('listing-locality'), 'Raipur');
    await _enter(tester, const Key('listing-address'), 'DEMO address');
    await _enter(tester, const Key('listing-latitude'), '21.25');
    await _enter(tester, const Key('listing-longitude'), '81.63');
    await _enter(tester, const Key('listing-length'), '5.00');
    await _enter(tester, const Key('listing-width'), '2.50');
    await _enter(tester, const Key('listing-rate'), '30.50');
    await _enter(
      tester,
      const Key('listing-access-instructions'),
      'DEMO entrance',
    );
    await _scrollTo(tester, const Key('vehicle-SEDAN'));
    await tester.tap(find.byKey(const Key('vehicle-SEDAN')));
    await _scrollTo(tester, const Key('listing-day-1'));
    await tester.tap(find.byKey(const Key('listing-day-1')));
    await _scrollTo(tester, const Key('save-listing-draft'));
    await tester.tap(find.byKey(const Key('save-listing-draft')));
    await tester.pumpAndSettle();

    expect(find.text('DEMO M05 Bay'), findsOneWidget);
    await tester.tap(find.text('DEMO M05 Bay'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('listing-rate')))
          .controller
          ?.text,
      '30.50',
    );
    expect(
      tester
          .widget<CheckboxListTile>(find.byKey(const Key('listing-day-1')))
          .value,
      isTrue,
    );

    await _enter(tester, const Key('listing-title'), 'DEMO M05 Bay Revised');
    await _scrollTo(tester, const Key('save-listing-draft'));
    await tester.tap(find.byKey(const Key('save-listing-draft')));
    await tester.pumpAndSettle();
    expect(find.text('DEMO M05 Bay Revised'), findsOneWidget);
  });
}

Future<void> _enter(WidgetTester tester, Key field, String value) async {
  await _scrollTo(tester, field);
  await tester.enterText(find.byKey(field), value);
}

Future<void> _scrollTo(WidgetTester tester, Key field) =>
    tester.scrollUntilVisible(
      find.byKey(field),
      300,
      scrollable: find
          .descendant(
            of: find.byType(Scaffold).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
